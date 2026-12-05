-- Mesures après optimisation : Q03, Q04 et Q09
-- Utiliser le même lot que pour les mesures initiales.
SET DEFINE ON
SET VERIFY OFF
SET TIMING ON
SET PAGESIZE 100
SET LINESIZE 250

ACCEPT lot_import NUMBER PROMPT 'ID_LOT à mesurer : '
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT Q03 - Après indexation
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

PROMPT Q04 - Après indexation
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

PROMPT Q09 - Après vue matérialisée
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