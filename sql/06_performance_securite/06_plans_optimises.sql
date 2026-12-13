SET DEFINE ON
SET VERIFY OFF
SET SQLBLANKLINES ON
ACCEPT lot_import NUMBER PROMPT 'ID_LOT des plans optimises : '

SET PAGESIZE 100
SET LINESIZE 200

PROMPT Plan optimisé Q03
EXPLAIN PLAN SET STATEMENT_ID = 'Q03_OPT' FOR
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

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'Q03_OPT', 'BASIC +PREDICATE'));

PROMPT Plan optimisé Q04
EXPLAIN PLAN SET STATEMENT_ID = 'Q04_OPT' FOR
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

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'Q04_OPT', 'BASIC +PREDICATE'));

PROMPT Plan optimisé Q09
EXPLAIN PLAN SET STATEMENT_ID = 'Q09_OPT' FOR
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

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'Q09_OPT', 'BASIC +PREDICATE'));

UNDEFINE lot_import
