-- Plans réels après création de la vue matérialisée et des index.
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

ACCEPT lot_import NUMBER PROMPT 'ID_LOT des statistiques optimisées : '

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

PROMPT Q03 après indexation - résultat
SELECT /*+ gather_plan_statistics */ /* L5_Q03_OPT */ cle_personne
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

PROMPT Q03 après indexation - plan réel et blocs lus
SELECT p.plan_table_output
FROM (
    SELECT sql_id, child_number
    FROM v$sql
    WHERE sql_text LIKE
          'SELECT /*+ gather_plan_statistics */ /* L5_Q03_OPT */%'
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

PROMPT Q04 après indexation - résultat
SELECT /*+ gather_plan_statistics */ /* L5_Q04_OPT */ o.cle_personne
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

PROMPT Q04 après indexation - plan réel et blocs lus
SELECT p.plan_table_output
FROM (
    SELECT sql_id, child_number
    FROM v$sql
    WHERE sql_text LIKE
          'SELECT /*+ gather_plan_statistics */ /* L5_Q04_OPT */%'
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

PROMPT Q09 après vue matérialisée - résultat
SELECT /*+ gather_plan_statistics */ /* L5_Q09_OPT */
       cle_personne, reservations, montant
FROM mv_depenses_confirmees
WHERE id_lot = &&lot_import
  AND montant > (
      SELECT AVG(montant)
      FROM mv_depenses_confirmees
      WHERE id_lot = &&lot_import
  )
ORDER BY montant DESC, cle_personne
FETCH FIRST 20 ROWS ONLY;

PROMPT Q09 après vue matérialisée - plan réel et blocs lus
SELECT p.plan_table_output
FROM (
    SELECT sql_id, child_number
    FROM v$sql
    WHERE sql_text LIKE
          'SELECT /*+ gather_plan_statistics */ /* L5_Q09_OPT */%'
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