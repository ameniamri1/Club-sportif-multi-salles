-- À exécuter avec PROJET_MULTISITE.
-- Le rôle et le compte L5_LECTURE sont créés auparavant par SYS.
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'PROJET_MULTISITE' THEN
        RAISE_APPLICATION_ERROR(
            -20970, 'Utiliser la connexion PROJET_MULTISITE.'
        );
    END IF;
END;
/

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

-- Statistiques agrégées sans nom, email, téléphone ni clé de personne.
CREATE OR REPLACE VIEW v_stats_reservations_sec AS
SELECT id_lot,
       id_site,
       categorie,
       COUNT(*) AS operations_valides,
       SUM(CASE WHEN statut = 'CONFIRMEE' THEN 1 ELSE 0 END)
           AS reservations_confirmees,
       SUM(CASE WHEN statut = 'ANNULEE' THEN 1 ELSE 0 END)
           AS reservations_annulees,
       SUM(CASE WHEN statut = 'CONFIRMEE' THEN nb_places ELSE 0 END)
           AS places_confirmees,
       SUM(CASE WHEN statut = 'CONFIRMEE' THEN montant ELSE 0 END)
           AS chiffre_affaires_confirme
FROM v_operations_valides
GROUP BY id_lot, id_site, categorie
WITH READ ONLY;

-- Présentation des emails sous une valeur masquée.
-- Les emails réels restent uniquement dans les sources.
CREATE OR REPLACE VIEW v_usagers_email_masque AS
SELECT id_lot,
       numero_ligne,
       CASE
           WHEN email_normalise IS NULL THEN NULL
           ELSE '***@***'
       END AS email_masque
FROM v_usagers_source
WITH READ ONLY;

-- Le rôle reçoit uniquement les accès aux deux vues.
GRANT SELECT ON v_stats_reservations_sec
TO role_lecture_stats;

GRANT SELECT ON v_usagers_email_masque
TO role_lecture_stats;

PROMPT Objets créés
SELECT object_name, status
FROM user_objects
WHERE object_name IN (
    'V_STATS_RESERVATIONS_SEC',
    'V_USAGERS_EMAIL_MASQUE'
)
ORDER BY object_name;

PROMPT Droits accordés au rôle
SELECT grantee, table_name, privilege
FROM user_tab_privs
WHERE owner = USER
  AND grantee = 'ROLE_LECTURE_STATS'
ORDER BY table_name, privilege;

WHENEVER SQLERROR CONTINUE NONE