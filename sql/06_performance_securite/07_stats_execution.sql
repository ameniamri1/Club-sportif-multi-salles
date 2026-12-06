-- À exécuter AVANT la création des index et de la vue matérialisée.
-- Plans réels et statistiques de la dernière exécution.
SET DEFINE ON
SET VERIFY OFF
SET SQLBLANKLINES ON
SET SERVEROUTPUT OFF
SET PAGESIZE 500
SET LINESIZE 250
SET TIMING ON

COLUMN cle_personne FORMAT A80
COLUMN plan_table_output FORMAT A230

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT lot_import NUMBER PROMPT 'ID_LOT des statistiques initiales : '

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT Q03 initiale - résultat
SELECT /*+ gather_plan_statistics */ /* L5_Q03_INIT */ cle_personne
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

PROMPT Q03 initiale - plan réel et blocs lus
SELECT p.plan_table_output
FROM (
    SELECT sql_id, child_number
    FROM v$sql
    WHERE sql_text LIKE
          'SELECT /*+ gather_plan_statistics */ /* L5_Q03_INIT */%'
      AND parsing_schema_name = USER
      AND executions > 0
    ORDER BY last_active_time DESC, child_number DESC
    FETCH FIRST 1 ROW ONLY
) c,
TABLE(
    DBMS_XPLAN.DISPLAY_CURSOR(
        c.sql_id, c.child_number, 'ALLSTATS LAST +PREDICATE'
    )
) p;

PROMPT Q04 initiale - résultat
SELECT /*+ gather_plan_statistics */ /* L5_Q04_INIT */ o.cle_personne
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

PROMPT Q04 initiale - plan réel et blocs lus
SELECT p.plan_table_output
FROM (
    SELECT sql_id, child_number
    FROM v$sql
    WHERE sql_text LIKE
          'SELECT /*+ gather_plan_statistics */ /* L5_Q04_INIT */%'
      AND parsing_schema_name = USER
      AND executions > 0
    ORDER BY last_active_time DESC, child_number DESC
    FETCH FIRST 1 ROW ONLY
) c,
TABLE(
    DBMS_XPLAN.DISPLAY_CURSOR(
        c.sql_id, c.child_number, 'ALLSTATS LAST +PREDICATE'
    )
) p;

PROMPT Q09 initiale - résultat
WITH /* L5_Q09_INIT */ depenses AS (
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
SELECT /*+ gather_plan_statistics */
       cle_personne, reservations, montant
FROM comparaison
WHERE montant > moyenne
ORDER BY montant DESC, cle_personne
FETCH FIRST 20 ROWS ONLY;

PROMPT Q09 initiale - plan réel et blocs lus
SELECT p.plan_table_output
FROM (
    SELECT sql_id, child_number
    FROM v$sql
    WHERE sql_text LIKE 'WITH /* L5_Q09_INIT */%'
      AND parsing_schema_name = USER
      AND executions > 0
    ORDER BY last_active_time DESC, child_number DESC
    FETCH FIRST 1 ROW ONLY
) c,
TABLE(
    DBMS_XPLAN.DISPLAY_CURSOR(
        c.sql_id, c.child_number, 'ALLSTATS LAST +PREDICATE'
    )
) p;

SET TIMING OFF
UNDEFINE lot_import
WHENEVER SQLERROR CONTINUE NONE