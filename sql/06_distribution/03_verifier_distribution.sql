-- L6_PARIS, sur une nouvelle connexion pour chaque étape de panne/reprise.
SET SERVEROUTPUT ON
SET LINESIZE 160
SELECT id_site, COUNT(*) AS ressources FROM v_ressources_globales GROUP BY id_site ORDER BY id_site;
SELECT id_site, COUNT(*) AS operations, COUNT(DISTINCT id_operation) AS ids_distincts
FROM v_operations_globales GROUP BY id_site ORDER BY id_site;
SELECT COUNT(*) AS total_operations, COUNT(DISTINCT id_operation) AS total_distinct
FROM v_operations_globales;
SELECT COUNT(*) AS operations_lyon FROM operation@l6_lyon;
