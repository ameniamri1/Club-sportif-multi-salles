-- Démonstration de l'anomalie : contrôle sans verrouillage.
-- Aucun COMMIT : suivre l'ordre A, B, COMMIT A, COMMIT B.
SET DEFINE ON
SET VERIFY OFF
SET SERVEROUTPUT ON
SET AUTOCOMMIT OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT session_test CHAR PROMPT 'Session de test (A ou B) : '

DECLARE
    v_session VARCHAR2(10) := UPPER(TRIM('&&session_test'));
    v_groupe groupe_operation.id_groupe%TYPE;
    v_premier_id NUMBER;
    v_usager NUMBER;
    v_occupees NUMBER;
    v_nombre NUMBER;
BEGIN
    IF v_session = 'A' THEN
        v_premier_id := 900000101;
    ELSIF v_session = 'B' THEN
        v_premier_id := 900000103;
    ELSE
        RAISE_APPLICATION_ERROR(-20983, 'Saisir A ou B.');
    END IF;

    v_groupe := 'L4_CONC_SANS_' || v_session;

    SELECT COUNT(*) INTO v_nombre
    FROM ressource
    WHERE id_ressource IN (900000001, 900000002);

    IF v_nombre <> 2 THEN
        RAISE_APPLICATION_ERROR(-20984, 'Cours de test absents.');
    END IF;

    SELECT MIN(id_usager) INTO v_usager FROM usager;

    -- Lecture de la capacité sans SELECT FOR UPDATE.
    FOR cours IN (
        SELECT id_ressource, capacite
        FROM ressource
        WHERE id_ressource IN (900000001, 900000002)
        ORDER BY id_ressource
    ) LOOP
        SELECT NVL(SUM(nb_places), 0)
        INTO v_occupees
        FROM operation
        WHERE id_ressource = cours.id_ressource
          AND statut = 'CONFIRMEE';

        DBMS_OUTPUT.PUT_LINE(
            'Session ' || v_session
            || ' : cours ' || cours.id_ressource
            || ', places visibles=' || v_occupees
            || ', capacité=' || cours.capacite
        );

        IF v_occupees + 1 > cours.capacite THEN
            RAISE_APPLICATION_ERROR(-20985, 'Cours complet.');
        END IF;
    END LOOP;

    INSERT INTO groupe_operation (id_groupe)
    VALUES (v_groupe);

    INSERT INTO operation (
        id_operation, id_usager, id_ressource,
        date_execution, nb_places, montant, statut, id_groupe
    ) VALUES (
        v_premier_id, v_usager, 900000001,
        TIMESTAMP '2026-01-01 10:00:00',
        1, 10, 'CONFIRMEE', v_groupe
    );

    INSERT INTO operation (
        id_operation, id_usager, id_ressource,
        date_execution, nb_places, montant, statut, id_groupe
    ) VALUES (
        v_premier_id + 1, v_usager, 900000002,
        TIMESTAMP '2026-01-01 10:00:00',
        1, 10, 'CONFIRMEE', v_groupe
    );

    DBMS_OUTPUT.PUT_LINE(
        'Session ' || v_session
        || ' : groupe inséré, transaction NON VALIDEE.'
    );
END;
/

UNDEFINE session_test
WHENEVER SQLERROR CONTINUE NONE