-- MODIFICATION DE BASE : BROUILLON NON EXECUTE, autorisation explicite requise.
-- Etape E2 uniquement. Aucun fragment, lien ou chargement.
-- Connexion : SYSTEM dans FREEPDB1 ; SQL Developer 26.2, F5.
-- Prerequis : precontrole administratif valide, noms libres et tablespaces ONLINE.
-- Valider d'abord la saisie fictive et la methode de gestion des secrets.
-- Aucun SPOOL, capture ou export de la preparation avec de vrais secrets.
-- Les mots de passe sont distincts, saisis a l'execution, jamais dans le fichier.
-- Pour ce gabarit de substitution, utiliser au moins 24 caracteres ASCII choisis
-- parmi lettres, chiffres, _, #, $ ; pas de guillemet, apostrophe, &, ni retour ligne.
-- Cette convention de saisie ne constitue pas une politique de securite generale.
-- Les erreurs de preparation peuvent exposer du texte : ne pas les partager
-- sans controle local. Ne jamais remplacer la variable par un secret dans le fichier.
-- Les DDL ne sont pas annulables par ROLLBACK : en cas d'echec partiel,
-- examiner l'etat avant toute relance. Aucun DROP ou remplacement automatique.

SET DEFINE ON
SET VERIFY OFF
SET ECHO OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT autorisation_e2 CHAR PROMPT 'Apres autorisation et test de saisie, taper CREER_E2 : '
DECLARE
    v_nombre NUMBER;
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'SYSTEM'
       OR SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') <> 'SYSTEM'
       OR SYS_CONTEXT('USERENV', 'CON_NAME') <> 'FREEPDB1' THEN
        RAISE_APPLICATION_ERROR(-20060, 'Connexion SYSTEM / FREEPDB1 requise.');
    END IF;
    IF '&autorisation_e2' <> 'CREER_E2' THEN
        RAISE_APPLICATION_ERROR(-20061, 'Creation non confirmee.');
    END IF;
    SELECT COUNT(*) INTO v_nombre FROM dba_users
    WHERE username IN ('L6_PARIS', 'L6_VILLEURBANNE', 'L6_VENISSIEUX', 'L6_LYON');
    IF v_nombre <> 0 THEN
        RAISE_APPLICATION_ERROR(-20062, 'Compte L6 deja present : examiner sans remplacer.');
    END IF;
    SELECT COUNT(*) INTO v_nombre FROM dba_tablespaces
    WHERE (tablespace_name = 'USERS' AND contents = 'PERMANENT' AND status = 'ONLINE')
       OR (tablespace_name = 'TEMP' AND contents = 'TEMPORARY' AND status = 'ONLINE');
    IF v_nombre <> 2 THEN
        RAISE_APPLICATION_ERROR(-20063, 'Tablespaces USERS/TEMP a verifier.');
    END IF;
END;
/
UNDEFINE autorisation_e2

ACCEPT mdp_paris CHAR PROMPT 'Secret L6_PARIS : ' HIDE
CREATE USER L6_PARIS IDENTIFIED BY "&mdp_paris"
    DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP
    QUOTA 0 ON USERS PROFILE DEFAULT;
UNDEFINE mdp_paris
GRANT CREATE SESSION TO L6_PARIS;

ACCEPT mdp_villeurbanne CHAR PROMPT 'Secret L6_VILLEURBANNE : ' HIDE
CREATE USER L6_VILLEURBANNE IDENTIFIED BY "&mdp_villeurbanne"
    DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP
    QUOTA 0 ON USERS PROFILE DEFAULT;
UNDEFINE mdp_villeurbanne
GRANT CREATE SESSION TO L6_VILLEURBANNE;

ACCEPT mdp_venissieux CHAR PROMPT 'Secret L6_VENISSIEUX : ' HIDE
CREATE USER L6_VENISSIEUX IDENTIFIED BY "&mdp_venissieux"
    DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP
    QUOTA 0 ON USERS PROFILE DEFAULT;
UNDEFINE mdp_venissieux
GRANT CREATE SESSION TO L6_VENISSIEUX;

ACCEPT mdp_lyon CHAR PROMPT 'Secret L6_LYON : ' HIDE
CREATE USER L6_LYON IDENTIFIED BY "&mdp_lyon"
    DEFAULT TABLESPACE USERS TEMPORARY TABLESPACE TEMP
    QUOTA 0 ON USERS PROFILE DEFAULT;
UNDEFINE mdp_lyon
GRANT CREATE SESSION TO L6_LYON;

PROMPT Preparation terminee : ouvrir une nouvelle feuille pour les preuves SELECT.
WHENEVER SQLERROR CONTINUE NONE
