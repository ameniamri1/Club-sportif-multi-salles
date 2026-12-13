-- VERIFICATION SELECT UNIQUEMENT : a executer dans chacune des 4 connexions L6.
-- SQL Developer 26.2 : Ctrl+Entree. Ne pas executer depuis SYSTEM ou AMENI.
-- Aucun mot de passe dans le SQL : utiliser les connexions de SQL Developer.
-- Preuves L6_E2_03 a L6_E2_06, detaillees dans le guide des captures.
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS service,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       (SELECT COUNT(*) FROM user_tables) AS tables_possedees,
       (SELECT COUNT(*) FROM user_db_links) AS liens_possedes
FROM dual;
