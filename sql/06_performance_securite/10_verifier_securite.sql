-- À exécuter avec la connexion L5-LECTURE.
SET DEFINE ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET PAGESIZE 100
SET LINESIZE 250

COLUMN compte FORMAT A20
COLUMN conteneur FORMAT A20
COLUMN role FORMAT A30
COLUMN categorie FORMAT A20
COLUMN email_masque FORMAT A15

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT lot_import NUMBER PROMPT 'ID_LOT à vérifier : '

BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'L5_LECTURE' THEN
        RAISE_APPLICATION_ERROR(
            -20970, 'Utiliser la connexion L5-LECTURE.'
        );
    END IF;
END;
/

PROMPT Identité du compte de test
SELECT USER AS compte,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS conteneur
FROM dual;

PROMPT Rôles actifs
SELECT role
FROM session_roles
ORDER BY role;

PROMPT Accès autorisé aux statistiques sans identité personnelle
SELECT *
FROM PROJET_MULTISITE.v_stats_reservations_sec
WHERE id_lot = &&lot_import
ORDER BY id_site, categorie;

PROMPT Vérification des totaux visibles
SELECT SUM(operations_valides) AS operations_valides,
       SUM(reservations_confirmees) AS confirmees,
       SUM(chiffre_affaires_confirme) AS chiffre_affaires
FROM PROJET_MULTISITE.v_stats_reservations_sec
WHERE id_lot = &&lot_import;

PROMPT Accès autorisé aux emails masqués
SELECT numero_ligne, email_masque
FROM PROJET_MULTISITE.v_usagers_email_masque
WHERE id_lot = &&lot_import
ORDER BY numero_ligne
FETCH FIRST 10 ROWS ONLY;

PROMPT Vérification du masquage sur toutes les lignes du lot
SELECT COUNT(*) AS lignes_visibles,
       SUM(
           CASE
               WHEN email_masque IS NOT NULL
                AND email_masque <> '***@***'
               THEN 1 ELSE 0
           END
       ) AS valeurs_non_masquees
FROM PROJET_MULTISITE.v_usagers_email_masque
WHERE id_lot = &&lot_import;

PROMPT Vérification des accès directs interdits
DECLARE
    PROCEDURE verifier_refus(p_objet VARCHAR2) IS
        v_nombre NUMBER;
    BEGIN
        BEGIN
            EXECUTE IMMEDIATE
                'SELECT COUNT(*) FROM ' || p_objet
                INTO v_nombre;
        EXCEPTION
            WHEN OTHERS THEN
                IF SQLCODE IN (-942, -1031) THEN
                    DBMS_OUTPUT.PUT_LINE(
                        'REFUS CONFIRME : ' || p_objet
                        || ' ; ' || SQLERRM
                    );
                    RETURN;
                END IF;
                RAISE;
        END;

        RAISE_APPLICATION_ERROR(
            -20971, 'Accès direct inattendu à ' || p_objet
        );
    END;
BEGIN
    verifier_refus('PROJET_MULTISITE.BRUT_USAGER');
    verifier_refus('PROJET_MULTISITE.USAGER');
    verifier_refus('PROJET_MULTISITE.V_USAGERS_SOURCE');
    verifier_refus('PROJET_MULTISITE.MV_DEPENSES_CONFIRMEES');
END;
/

UNDEFINE lot_import
WHENEVER SQLERROR CONTINUE NONE