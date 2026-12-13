-- Plans estimés avant optimisation.
SET DEFINE ON
SET VERIFY OFF
SET SQLBLANKLINES ON
SET PAGESIZE 100
SET LINESIZE 250

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT lot_import NUMBER PROMPT 'ID_LOT des plans initiaux : '

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT Plan initial Q03
EXPLAIN PLAN SET STATEMENT_ID = 'Q03_INIT' FOR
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

SELECT *
FROM TABLE(
    DBMS_XPLAN.DISPLAY(
        NULL,
        'Q03_INIT',
        'TYPICAL +PREDICATE'
    )
);

PROMPT Plan initial Q04
EXPLAIN PLAN SET STATEMENT_ID = 'Q04_INIT' FOR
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

SELECT *
FROM TABLE(
    DBMS_XPLAN.DISPLAY(
        NULL,
        'Q04_INIT',
        'TYPICAL +PREDICATE'
    )
);

PROMPT Plan initial Q09
EXPLAIN PLAN SET STATEMENT_ID = 'Q09_INIT' FOR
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
SELECT cle_personne,
       reservations,
       montant
FROM comparaison
WHERE montant > moyenne
ORDER BY montant DESC, cle_personne
FETCH FIRST 20 ROWS ONLY;

SELECT *
FROM TABLE(
    DBMS_XPLAN.DISPLAY(
        NULL,
        'Q09_INIT',
        'TYPICAL +PREDICATE'
    )
);

UNDEFINE lot_import
WHENEVER SQLERROR CONTINUE NONE
