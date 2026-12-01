-- PREPARATION CLIENT UNIQUEMENT : aucun DDL ni DML.
-- SQL Developer 26.2, F5, connexion sans transaction en attente.
-- Saisir uniquement SAISIE_FICTIVE_26_2, jamais un vrai mot de passe.
-- Verifier le masquage a l'ecran, la sortie et l'historique local.
-- Ne pas capturer ce test dans le rapport : il ne prouve pas une exigence L6.
-- Aucun comportement HIDE n'a encore ete teste sur le client d'Ameni.
SET DEFINE ON
SET ECHO OFF
SET VERIFY OFF
ACCEPT test_l6 CHAR PROMPT 'Valeur fictive SAISIE_FICTIVE_26_2 : ' HIDE
SELECT LENGTH('&test_l6') AS longueur_fictive FROM dual;
UNDEFINE test_l6
-- Attendu : 19. Si saisie en clair, commande non reconnue ou fuite dans une
-- sortie, arreter et revoir la methode avant tout vrai secret.
