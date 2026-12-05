-- Exécuter dans A, puis dans B, sans valider A immédiatement.
SET DEFINE ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET AUTOCOMMIT OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT session_test CHAR PROMPT 'Session de test (A ou B) : '

DECLARE
    v_session VARCHAR2(10) := UPPER(TRIM('&&session_test'));
    v_operations pkg_reservation.t_liste_operations;
    v_premier_id NUMBER;
    v_usager NUMBER;
    v_debut NUMBER;
BEGIN
    IF v_session = 'A' THEN
        v_premier_id := 900000101;
    ELSIF v_session = 'B' THEN
        v_premier_id := 900000103;
    ELSE
        RAISE_APPLICATION_ERROR(-20983, 'Saisir A ou B.');
    END IF;

    SELECT MIN(id_usager) INTO v_usager FROM usager;

    FOR i IN 1 .. 2 LOOP
        v_operations(i).id_operation := v_premier_id + i - 1;
        v_operations(i).id_usager := v_usager;
        v_operations(i).id_ressource := 900000000 + i;
        v_operations(i).date_execution :=
            TIMESTAMP '2026-01-01 10:00:00';
        v_operations(i).nb_places := 1;
        v_operations(i).montant := 10;
        v_operations(i).statut := 'CONFIRMEE';
    END LOOP;

    v_debut := DBMS_UTILITY.GET_TIME;

    BEGIN
        pkg_reservation.creer_groupe(
            'L4_CONC_AVEC_' || v_session,
            v_operations
        );

        DBMS_OUTPUT.PUT_LINE(
            'Session ' || v_session
            || ' : groupe inséré, transaction NON VALIDEE.'
        );
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20107 AND v_session = 'B' THEN
                DBMS_OUTPUT.PUT_LINE(
                    'Session B : refus attendu : ' || SQLERRM
                );
            ELSE
                RAISE;
            END IF;
    END;

    DBMS_OUTPUT.PUT_LINE(
        'Durée de l''appel : '
        || (DBMS_UTILITY.GET_TIME - v_debut) / 100 || ' secondes.'
    );
END;
/

UNDEFINE session_test
WHENEVER SQLERROR CONTINUE NONE