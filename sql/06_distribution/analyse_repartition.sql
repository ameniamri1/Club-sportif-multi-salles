-- L6.1 : analyse des volumes et des flux, sans modification des donnees.
-- Prerequis : schema L1, CSV charges et vues de validate_data.sql creees.
-- Ordre : apres L2 et ses controles C1-C9, avant toute fragmentation.
-- Connexion : proprietaire des tables et vues L2 (AMENI pour l'essai local).
-- Utiliser une connexion sans transaction en attente, puis lancer avec F5.
-- Configuration : saisir le lot de cette installation (1 localement ;
-- le lot 6 des preuves historiques n'est pas un identifiant universel).
-- Aucun identifiant de connexion ni mot de passe n'est inclus.
-- Les controles L2 reutilises ci-dessous ciblent le jeu officiel du groupe 08.
-- Attendus et resultats observes : docs/L6_distribution/analyse_besoins.md.
-- Ce fichier assemble les quatre requetes executees separement dans SQL Developer.
-- L'execution du fichier assemble reste a verifier.

SET DEFINE ON
SET VERIFY OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET PAGESIZE 100
SET LINESIZE 250
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT lot_import NUMBER PROMPT 'ID_LOT a analyser pour L6 : '

-- Les vues L2 convertissent des nombres textuels avec les parametres de session.
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
@@../02_import/verifier_lot.sql
@@../02_import/verifier_analyse.sql

PROMPT L6.1-A - Repartition par site
-- Agreger avant les jointures pour ne pas multiplier les lignes.
-- Les adherents sont des lignes sources, pas des personnes rapprochees.
WITH adherents_par_site AS (
    SELECT id_salle, COUNT(*) AS adherents_bruts
    FROM brut_usager
    WHERE id_lot = &&lot_import
    GROUP BY id_salle
), cours_par_site AS (
    SELECT id_salle, COUNT(*) AS cours
    FROM v_ressources_source
    WHERE id_lot = &&lot_import
    GROUP BY id_salle
), reservations_par_site AS (
    SELECT id_site,
           COUNT(*) AS reservations_valides,
           SUM(CASE WHEN statut = 'CONFIRMEE' THEN 1 ELSE 0 END)
               AS confirmees_valides
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
    GROUP BY id_site
), repartition AS (
    SELECT s.id_salle, s.ville, s.role,
           NVL(a.adherents_bruts, 0) AS adherents_bruts,
           NVL(c.cours, 0) AS cours,
           NVL(r.reservations_valides, 0) AS reservations_valides,
           NVL(r.confirmees_valides, 0) AS confirmees_valides
    FROM brut_salle s
    LEFT JOIN adherents_par_site a ON a.id_salle = s.id_salle
    LEFT JOIN cours_par_site c ON c.id_salle = s.id_salle
    LEFT JOIN reservations_par_site r ON r.id_site = s.id_salle
    WHERE s.id_lot = &&lot_import
)
SELECT id_salle, ville, role, adherents_bruts, cours,
       reservations_valides, confirmees_valides,
       ROUND(100 * reservations_valides
           / NULLIF(SUM(reservations_valides) OVER (), 0), 2)
           AS part_reservations_pct
FROM repartition
ORDER BY id_salle;

PROMPT L6.1-B - Flux du site de rattachement vers le site du cours
-- Le site de reservation est celui du cours ; le rattachement ne le limite pas.
-- Les annulations valides sont incluses. On compte des reservations.
SELECT a.ville AS salle_rattachement,
       c.ville AS salle_du_cours,
       CASE WHEN u.id_salle = o.id_site THEN 'MEME SITE'
            ELSE 'AUTRE SITE' END AS type_reservation,
       COUNT(*) AS reservations_valides
FROM v_operations_valides o
JOIN brut_usager u
    ON u.id_lot = o.id_lot AND u.id_adherent = o.id_adherent
JOIN brut_salle a
    ON a.id_lot = u.id_lot AND a.id_salle = u.id_salle
JOIN brut_salle c
    ON c.id_lot = o.id_lot AND c.id_salle = o.id_site
WHERE o.id_lot = &&lot_import
GROUP BY a.ville, c.ville,
         CASE WHEN u.id_salle = o.id_site THEN 'MEME SITE'
              ELSE 'AUTRE SITE' END
ORDER BY a.ville, c.ville;

PROMPT L6.1-C - Groupes selon le nombre de sites engages
-- Meme perimetre que C8 : operations valides, annulations comprises.
WITH groupes AS (
    SELECT id_groupe,
           COUNT(DISTINCT id_site) AS nombre_sites,
           COUNT(*) AS nombre_reservations
    FROM v_operations_valides
    WHERE id_lot = &&lot_import AND id_groupe IS NOT NULL
    GROUP BY id_groupe
)
SELECT nombre_sites,
       COUNT(*) AS nombre_groupes,
       SUM(nombre_reservations) AS reservations_concernees
FROM groupes
GROUP BY nombre_sites
ORDER BY nombre_sites;

PROMPT L6.1-D - Trois journees les plus chargees par site en janvier 2026
-- Periode : date de reservation, pas date du cours ; annulations valides incluses.
-- Janvier 2026 contient la journee maximale deja identifiee par C4.
-- Mesure journaliere : ne permet pas de deduire la concurrence ou un debit de pointe.
WITH activite_journaliere AS (
    SELECT id_site,
           TRUNC(CAST(date_reservation AS DATE)) AS jour,
           COUNT(*) AS reservations
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
      AND date_reservation >= TIMESTAMP '2026-01-01 00:00:00'
      AND date_reservation <  TIMESTAMP '2026-02-01 00:00:00'
    GROUP BY id_site,
             TRUNC(CAST(date_reservation AS DATE))
), classement AS (
    SELECT id_site,
           jour,
           reservations,
           SUM(reservations) OVER (
               PARTITION BY id_site
           ) AS total_janvier,
           ROW_NUMBER() OVER (
               PARTITION BY id_site
               ORDER BY reservations DESC, jour
           ) AS rang
    FROM activite_journaliere
)
SELECT s.ville,
       c.rang,
       TO_CHAR(c.jour, 'YYYY-MM-DD') AS jour,
       c.reservations AS reservations_du_jour,
       c.total_janvier,
       ROUND(100 * c.reservations / c.total_janvier, 2) AS part_du_mois_pct
FROM classement c
JOIN brut_salle s
    ON s.id_lot = &&lot_import AND s.id_salle = c.id_site
WHERE c.rang <= 3
ORDER BY s.id_salle, c.rang;

-- Verifier les totaux et les valeurs de reference dans le document associe.
-- Conserver la sortie et les captures (requete, resultat, connexion visibles).
-- Le reglage NLS reste actif dans cette session ; aucune donnee n'est modifiee.
UNDEFINE lot_import
WHENEVER SQLERROR CONTINUE NONE
