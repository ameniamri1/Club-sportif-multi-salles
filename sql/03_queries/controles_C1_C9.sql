-- Contrôles C1 à C9 sur les données du lot choisi.
-- Exécuter le fichier entier avec F5, connexion PROJET_MULTISITE.
SET DEFINE ON
SET VERIFY OFF
SET SQLBLANKLINES ON
SET PAGESIZE 100
SET LINESIZE 220
SET FEEDBACK ON

COLUMN nom FORMAT A28
COLUMN id_site FORMAT A10
COLUMN categorie FORMAT A20

ACCEPT lot_import NUMBER PROMPT 'ID_LOT à contrôler : '

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT C1 - Nombre de personnes distinctes
SELECT COUNT(DISTINCT cle_personne) AS c1_personnes
FROM v_usagers_source
WHERE id_lot = &&lot_import;

PROMPT C2 - Opérations invalides et répartition par motif
SELECT COUNT(*) AS c2_operations_invalides,
       SUM(ressource_absente) AS ressources_absentes,
       SUM(montant_negatif) AS montants_negatifs,
       SUM(date_tardive) AS reservations_tardives
FROM v_operations_validation
WHERE id_lot = &&lot_import
  AND est_valide = 0;

PROMPT C3 - Opérations valides confirmées
SELECT COUNT(*) AS c3_confirmees
FROM v_operations_valides
WHERE id_lot = &&lot_import
  AND statut = 'CONFIRMEE';

PROMPT C4 - Journée avec le plus d'opérations valides, tous statuts
SELECT TO_CHAR(
           TRUNC(CAST(date_reservation AS DATE)),
           'YYYY-MM-DD'
       ) AS c4_jour,
       COUNT(*) AS operations
FROM v_operations_valides
WHERE id_lot = &&lot_import
GROUP BY TRUNC(CAST(date_reservation AS DATE))
ORDER BY operations DESC,
         TRUNC(CAST(date_reservation AS DATE))
FETCH FIRST 1 ROW ONLY;

PROMPT C5 - Chiffre d'affaires valide confirmé par site
WITH activite AS (
    SELECT id_lot,
           id_site,
           SUM(montant) AS chiffre_affaires
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
      AND statut = 'CONFIRMEE'
    GROUP BY id_lot, id_site
)
SELECT s.id_salle AS id_site,
       s.nom,
       NVL(a.chiffre_affaires, 0) AS c5_chiffre_affaires
FROM brut_salle s
LEFT JOIN activite a
       ON a.id_lot = s.id_lot
      AND a.id_site = s.id_salle
WHERE s.id_lot = &&lot_import
ORDER BY s.id_salle;

PROMPT C6 - Personnes avec des opérations valides dans au moins deux sites
SELECT COUNT(*) AS c6_personnes_multisites
FROM (
    SELECT cle_personne
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
    GROUP BY cle_personne
    HAVING COUNT(DISTINCT id_site) >= 2
);

PROMPT C7 - Ressources en sur-réservation
WITH occupation AS (
    SELECT id_lot,
           id_cours,
           SUM(nb_places) AS places_confirmees
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
      AND statut = 'CONFIRMEE'
    GROUP BY id_lot, id_cours
)
SELECT COUNT(*) AS c7_ressources_surchargees
FROM occupation o
JOIN v_ressources_source r
  ON r.id_lot = o.id_lot
 AND r.id_cours = o.id_cours
WHERE o.places_confirmees > r.capacite;

PROMPT C8 - Groupes avec des opérations valides dans au moins deux sites
SELECT COUNT(*) AS c8_groupes_multisites
FROM (
    SELECT id_groupe
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
      AND id_groupe IS NOT NULL
    GROUP BY id_groupe
    HAVING COUNT(DISTINCT id_site) >= 2
);

PROMPT C9 - Places valides confirmées par catégorie
SELECT categorie,
       SUM(nb_places) AS c9_places_confirmees
FROM v_operations_valides
WHERE id_lot = &&lot_import
  AND statut = 'CONFIRMEE'
GROUP BY categorie
ORDER BY categorie;

UNDEFINE lot_import