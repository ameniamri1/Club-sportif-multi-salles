-- À exécuter après les mesures initiales.
-- La vue stocke les dépenses confirmées par personne et par lot.
SET DEFINE ON
SET VERIFY OFF
SET TIMING ON
SET PAGESIZE 100
SET LINESIZE 250

COLUMN cle_personne FORMAT A80

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT lot_import NUMBER PROMPT 'ID_LOT à vérifier : '

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT Création et chargement de la vue matérialisée
CREATE MATERIALIZED VIEW mv_depenses_confirmees
BUILD IMMEDIATE
REFRESH COMPLETE ON DEMAND
AS
SELECT id_lot,
       cle_personne,
       COUNT(*) AS reservations,
       SUM(montant) AS montant
FROM v_operations_valides
WHERE statut = 'CONFIRMEE'
GROUP BY id_lot, cle_personne;

PROMPT Contrôle du contenu pour le lot choisi
SELECT id_lot,
       COUNT(*) AS personnes,
       SUM(reservations) AS reservations_confirmees,
       SUM(montant) AS montant_total
FROM mv_depenses_confirmees
WHERE id_lot = &&lot_import
GROUP BY id_lot;

PROMPT Comparaison complète avec les agrégats de la source
WITH reference AS (
    SELECT cle_personne,
           COUNT(*) AS reservations,
           SUM(montant) AS montant
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
      AND statut = 'CONFIRMEE'
    GROUP BY cle_personne
),
copie AS (
    SELECT cle_personne, reservations, montant
    FROM mv_depenses_confirmees
    WHERE id_lot = &&lot_import
)
SELECT COUNT(*) AS ecarts
FROM (
    SELECT *
    FROM (
        SELECT * FROM reference
        MINUS
        SELECT * FROM copie
    )
    UNION ALL
    SELECT *
    FROM (
        SELECT * FROM copie
        MINUS
        SELECT * FROM reference
    )
);

PROMPT Q09 utilisant la vue matérialisée
SELECT cle_personne, reservations, montant
FROM mv_depenses_confirmees
WHERE id_lot = &&lot_import
  AND montant > (
      SELECT AVG(montant)
      FROM mv_depenses_confirmees
      WHERE id_lot = &&lot_import
  )
ORDER BY montant DESC, cle_personne
FETCH FIRST 20 ROWS ONLY;

SET TIMING OFF
UNDEFINE lot_import
WHENEVER SQLERROR CONTINUE NONE