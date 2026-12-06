SET DEFINE ON
SET VERIFY OFF
SET TIMING ON
SET PAGESIZE 100
SET LINESIZE 250

ACCEPT lot_import NUMBER PROMPT 'ID_LOT à mesurer : '
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT Q03 - Version initiale
SELECT cle_personne
FROM (
    SELECT cle_personne
    FROM v_usagers_source
    WHERE id_lot = &&lot_import
    MINUS
    SELECT cle_personne
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
)
ORDER BY cle_personne
FETCH FIRST 20 ROWS ONLY;

PROMPT Q04 - Version initiale
SELECT o.cle_personne
FROM v_operations_valides o
JOIN brut_salle s
  ON s.id_lot = o.id_lot
 AND s.id_salle = o.id_site
 AND s.role = 'site'
WHERE o.id_lot = &&lot_import
  AND o.statut = 'CONFIRMEE'
GROUP BY o.id_lot, o.cle_personne
HAVING COUNT(DISTINCT o.id_site) = (
    SELECT COUNT(*)
    FROM brut_salle attendues
    WHERE attendues.id_lot = o.id_lot
      AND attendues.role = 'site'
)
ORDER BY o.cle_personne
FETCH FIRST 20 ROWS ONLY;

PROMPT Q09 - Version initiale
WITH depenses AS (
    SELECT cle_personne,
           COUNT(*) AS reservations,
           SUM(montant) AS montant
    FROM v_operations_valides
    WHERE id_lot = &&lot_import
      AND statut = 'CONFIRMEE'
    GROUP BY cle_personne
),
comparaison AS (
    SELECT d.*,
           AVG(montant) OVER () AS moyenne
    FROM depenses d
)
SELECT cle_personne, reservations, montant
FROM comparaison
WHERE montant > moyenne
ORDER BY montant DESC, cle_personne
FETCH FIRST 20 ROWS ONLY;

SET TIMING OFF
UNDEFINE lot_import