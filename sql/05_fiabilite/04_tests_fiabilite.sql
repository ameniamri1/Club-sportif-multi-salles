SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SET LINESIZE 200
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DECLARE
    v_operations pkg_reservation.t_liste_operations;
    v_usager NUMBER;
    v_categorie NUMBER;
    v_site_a NUMBER;
    v_site_b NUMBER;
    v_cours_a NUMBER;
    v_cours_b NUMBER;
    v_base NUMBER;
    v_nombre NUMBER;
    v_code NUMBER;

    PROCEDURE verifier(p_condition BOOLEAN, p_message VARCHAR2) IS
    BEGIN
        IF p_condition IS NULL OR NOT p_condition THEN
            RAISE_APPLICATION_ERROR(-20990, p_message);
        END IF;
    END;

    PROCEDURE saisir(
        p_index PLS_INTEGER,
        p_id NUMBER,
        p_cours NUMBER,
        p_places NUMBER
    ) IS
    BEGIN
        v_operations(p_index).id_operation := p_id;
        v_operations(p_index).id_usager := v_usager;
        v_operations(p_index).id_ressource := p_cours;
        v_operations(p_index).date_execution :=
            TIMESTAMP '2026-01-01 10:00:00';
        v_operations(p_index).nb_places := p_places;
        v_operations(p_index).montant := p_places * 10;
        v_operations(p_index).statut := 'CONFIRMEE';
    END;
BEGIN
    SAVEPOINT sp_tests_l4;

    -- Identifiants distincts des données déjà présentes.
    SELECT GREATEST(
        NVL((SELECT MAX(id_operation) FROM operation), 0),
        NVL((SELECT MAX(id_operation) FROM audit_operation), 0)
    ) + 1000 INTO v_base FROM dual;

    SELECT NVL(MAX(id_ressource), 0) + 1000
    INTO v_cours_a FROM ressource;
    v_cours_b := v_cours_a + 1;

    SELECT MIN(id_usager) INTO v_usager FROM usager;
    SELECT MIN(id_categorie) INTO v_categorie FROM categorie;
    SELECT MIN(id_site) INTO v_site_a
    FROM site WHERE type_site = 'SITE';
    SELECT MIN(id_site) INTO v_site_b
    FROM site WHERE type_site = 'SITE' AND id_site > v_site_a;

    verifier(
        v_usager IS NOT NULL AND v_categorie IS NOT NULL
        AND v_site_a IS NOT NULL AND v_site_b IS NOT NULL,
        'Données nécessaires aux tests absentes.'
    );

    SELECT COUNT(*) INTO v_nombre
    FROM groupe_operation
    WHERE id_groupe IN (
        'L4_TEST_OK', 'L4_TEST_CAPACITE', 'L4_TEST_ATOMICITE'
    );
    verifier(v_nombre = 0, 'Identifiants des groupes de test déjà utilisés.');

    INSERT INTO ressource (
        id_ressource, libelle, id_categorie, id_site,
        debut, duree_minutes, capacite, prix_unitaire
    ) VALUES (
        v_cours_a, 'TEST L4 - salle A', v_categorie, v_site_a,
        TIMESTAMP '2030-01-15 10:00:00', 60, 5, 10
    );

    INSERT INTO ressource (
        id_ressource, libelle, id_categorie, id_site,
        debut, duree_minutes, capacite, prix_unitaire
    ) VALUES (
        v_cours_b, 'TEST L4 - salle B', v_categorie, v_site_b,
        TIMESTAMP '2030-01-15 10:00:00', 60, 2, 10
    );

    -- T1 : groupe confirmé dans deux salles.
    saisir(1, v_base + 1, v_cours_a, 1);
    saisir(2, v_base + 2, v_cours_b, 1);
    pkg_reservation.creer_groupe('L4_TEST_OK', v_operations);

    SELECT COUNT(*), COUNT(DISTINCT r.id_site)
    INTO v_nombre, v_code
    FROM operation o
    JOIN ressource r ON r.id_ressource = o.id_ressource
    WHERE o.id_groupe = 'L4_TEST_OK';

    verifier(v_nombre = 2 AND v_code = 2, 'T1 : groupe multisite incorrect.');
    DBMS_OUTPUT.PUT_LINE(
        'T1 OK : 2 réservations confirmées dans 2 sites.'
    );

    -- T2 : demandes cumulées sur un même cours.
    -- Le cours B a une capacité de 2, dont 1 place déjà occupée.
    v_operations.DELETE;
    saisir(1, v_base + 3, v_cours_b, 1);
    saisir(2, v_base + 4, v_cours_b, 1);

    v_code := 0;
    BEGIN
        pkg_reservation.creer_groupe('L4_TEST_CAPACITE', v_operations);
    EXCEPTION
        WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier(v_code = -20107, 'T2 : erreur de capacité attendue non obtenue.');

    SELECT COUNT(*) INTO v_nombre
    FROM groupe_operation WHERE id_groupe = 'L4_TEST_CAPACITE';
    verifier(v_nombre = 0, 'T2 : groupe refusé encore présent.');

    SELECT COUNT(*) INTO v_nombre
    FROM operation WHERE id_operation IN (v_base + 3, v_base + 4);
    verifier(v_nombre = 0, 'T2 : réservations refusées encore présentes.');

    DBMS_OUTPUT.PUT_LINE(
        'T2 OK : ORA-20107 ; sur-réservation refusée ; aucune insertion.'
    );

    -- T3 : échec après une première insertion.
    -- La deuxième réservation réutilise une PK existante.
    v_operations.DELETE;
    saisir(1, v_base + 3, v_cours_a, 1);
    saisir(2, v_base + 1, v_cours_b, 1);

    v_code := 0;
    BEGIN
        pkg_reservation.creer_groupe('L4_TEST_ATOMICITE', v_operations);
    EXCEPTION
        WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier(v_code = -1, 'T3 : violation de clé unique attendue non obtenue.');

    SELECT COUNT(*) INTO v_nombre
    FROM groupe_operation WHERE id_groupe = 'L4_TEST_ATOMICITE';
    verifier(v_nombre = 0, 'T3 : groupe partiellement conservé.');

    SELECT COUNT(*) INTO v_nombre
    FROM operation WHERE id_operation = v_base + 3;
    verifier(v_nombre = 0, 'T3 : première insertion non annulée.');

    SELECT COUNT(*) INTO v_nombre
    FROM audit_operation WHERE id_operation = v_base + 3;
    verifier(v_nombre = 0, 'T3 : audit de l''insertion annulée encore présent.');

    SELECT COUNT(*) INTO v_nombre
    FROM operation WHERE id_groupe = 'L4_TEST_OK';
    verifier(v_nombre = 2, 'T3 : travail antérieur de l''appelant perdu.');

    DBMS_OUTPUT.PUT_LINE(
        'T3 OK : ORA-00001 ; groupe et première insertion annulés ;'
        || ' audit annulé ; groupe précédent conservé.'
    );

    -- T4 : trigger empêchant une réservation après le début du cours.
    v_code := 0;
    BEGIN
        UPDATE operation
        SET date_execution = TIMESTAMP '2031-01-01 10:00:00'
        WHERE id_operation = v_base + 1;
    EXCEPTION
        WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier(v_code = -20013, 'T4 : réservation tardive non refusée.');
    DBMS_OUTPUT.PUT_LINE(
        'T4 OK : ORA-20013 ; modification de date refusée.'
    );

    -- T5 : avancer un cours ne doit pas invalider ses réservations.
    v_code := 0;
    BEGIN
        UPDATE ressource
        SET debut = TIMESTAMP '2025-01-01 10:00:00'
        WHERE id_ressource = v_cours_a;
    EXCEPTION
        WHEN OTHERS THEN v_code := SQLCODE;
    END;
    verifier(v_code = -20015, 'T5 : déplacement du cours non refusé.');
    DBMS_OUTPUT.PUT_LINE(
        'T5 OK : ORA-20015 ; déplacement du cours refusé.'
    );

    -- T6 : audit des INSERT, UPDATE et DELETE.
    UPDATE operation
    SET montant = 11
    WHERE id_operation = v_base + 1;

    DELETE FROM operation WHERE id_operation = v_base + 2;

    SELECT COUNT(*) INTO v_nombre
    FROM audit_operation
    WHERE id_operation IN (v_base + 1, v_base + 2)
      AND type_action = 'INSERT';
    verifier(v_nombre = 2, 'T6 : audit INSERT incorrect.');

    SELECT COUNT(*) INTO v_nombre
    FROM audit_operation
    WHERE id_operation = v_base + 1
      AND type_action = 'UPDATE'
      AND ancien_montant = 10
      AND nouveau_montant = 11;
    verifier(v_nombre = 1, 'T6 : anciennes/nouvelles valeurs incorrectes.');

    SELECT COUNT(*) INTO v_nombre
    FROM audit_operation
    WHERE id_operation = v_base + 2
      AND type_action = 'DELETE';
    verifier(v_nombre = 1, 'T6 : audit DELETE absent.');

    DBMS_OUTPUT.PUT_LINE(
        'T6 OK : 2 INSERT, 1 UPDATE (montant 10 vers 11), 1 DELETE audités.'
    );

    -- Nettoyer les cours, groupes, opérations et audits de test.
    ROLLBACK TO sp_tests_l4;

    SELECT COUNT(*) INTO v_nombre
    FROM ressource WHERE id_ressource IN (v_cours_a, v_cours_b);
    verifier(v_nombre = 0, 'Nettoyage des cours incomplet.');

    SELECT COUNT(*) INTO v_nombre
    FROM operation
    WHERE id_operation BETWEEN v_base + 1 AND v_base + 4;
    verifier(v_nombre = 0, 'Nettoyage des opérations incomplet.');

    SELECT COUNT(*) INTO v_nombre
    FROM audit_operation
    WHERE id_operation BETWEEN v_base + 1 AND v_base + 4;
    verifier(v_nombre = 0, 'Nettoyage des audits incomplet.');

    DBMS_OUTPUT.PUT_LINE(
        'BILAN : 6 tests réussis ; données de test annulées.'
    );
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO sp_tests_l4;
        DBMS_OUTPUT.PUT_LINE('ECHEC : ' || SQLERRM);
        RAISE;
END;
/

WHENEVER SQLERROR CONTINUE NONE