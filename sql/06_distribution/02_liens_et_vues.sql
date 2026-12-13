-- L6_PARIS dans FREEPDB1, après création des fragments. Lancer avec F5.
-- Saisir les secrets E2 au clavier et garder l'écho et le spool désactivés.
-- Le descripteur est résolu depuis Oracle, pas depuis le poste SQL Developer.
SET DEFINE ON
SET ECHO OFF
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT service_l6 CHAR DEFAULT '//localhost:1521/FREEPDB1' PROMPT 'Adresse Oracle vue du serveur [//localhost:1521/FREEPDB1] : '
ACCEPT mdp_vil CHAR PROMPT 'Secret L6_VILLEURBANNE : ' HIDE
CREATE DATABASE LINK l6_villeurbanne CONNECT TO l6_villeurbanne IDENTIFIED BY "&mdp_vil" USING '&service_l6';
UNDEFINE mdp_vil
ACCEPT mdp_ven CHAR PROMPT 'Secret L6_VENISSIEUX : ' HIDE
CREATE DATABASE LINK l6_venissieux CONNECT TO l6_venissieux IDENTIFIED BY "&mdp_ven" USING '&service_l6';
UNDEFINE mdp_ven
ACCEPT mdp_lyo CHAR PROMPT 'Secret L6_LYON : ' HIDE
CREATE DATABASE LINK l6_lyon CONNECT TO l6_lyon IDENTIFIED BY "&mdp_lyo" USING '&service_l6';
UNDEFINE mdp_lyo
UNDEFINE service_l6

CREATE VIEW v_ressources_globales AS
SELECT id_ressource, libelle, id_categorie, id_site, debut, duree_minutes, capacite, prix_unitaire
FROM ressource@l6_villeurbanne
UNION ALL
SELECT id_ressource, libelle, id_categorie, id_site, debut, duree_minutes, capacite, prix_unitaire
FROM ressource@l6_venissieux
UNION ALL
SELECT id_ressource, libelle, id_categorie, id_site, debut, duree_minutes, capacite, prix_unitaire
FROM ressource@l6_lyon
WITH READ ONLY;

-- Vue de reporting sans identifiant d'adhérent ni coordonnées.
CREATE VIEW v_operations_globales AS
SELECT 2 AS id_site, id_operation, id_ressource, date_execution, nb_places, montant, statut, id_groupe
FROM operation@l6_villeurbanne
UNION ALL
SELECT 3, id_operation, id_ressource, date_execution, nb_places, montant, statut, id_groupe
FROM operation@l6_venissieux
UNION ALL
SELECT 4, id_operation, id_ressource, date_execution, nb_places, montant, statut, id_groupe
FROM operation@l6_lyon
WITH READ ONLY;
WHENEVER SQLERROR CONTINUE NONE
