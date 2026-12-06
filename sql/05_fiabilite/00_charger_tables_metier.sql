-- À exécuter après validate_data.sql, avant les triggers de L4.
SET DEFINE ON
SET VERIFY OFF
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ACCEPT lot_import NUMBER PROMPT 'ID_LOT à charger dans les tables métier : '

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

DECLARE
    v_lot NUMBER := &&lot_import;
    v_nombre NUMBER;
    v_id_usager usager.id_usager%TYPE;
    v_attendu NUMBER;
BEGIN
    -- Ce chargement initial exige des tables métier vides.
    SELECT
        (SELECT COUNT(*) FROM site)
      + (SELECT COUNT(*) FROM categorie)
      + (SELECT COUNT(*) FROM usager)
      + (SELECT COUNT(*) FROM usager_source)
      + (SELECT COUNT(*) FROM ressource)
      + (SELECT COUNT(*) FROM groupe_operation)
      + (SELECT COUNT(*) FROM operation)
    INTO v_nombre
    FROM dual;

    IF v_nombre <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20040, 'Tables métier non vides : chargement interrompu.'
        );
    END IF;

    SELECT COUNT(*) INTO v_nombre
    FROM lot_source WHERE id_lot = v_lot;

    IF v_nombre <> 1 THEN
        RAISE_APPLICATION_ERROR(-20041, 'Lot inexistant.');
    END IF;

    INSERT INTO site (id_site, nom, ville, type_site)
    SELECT TO_NUMBER(id_salle), nom, ville,
           CASE WHEN TO_NUMBER(id_salle) = 1
                THEN 'SIEGE' ELSE 'SITE' END
    FROM brut_salle
    WHERE id_lot = v_lot;

    INSERT INTO categorie (libelle)
    SELECT DISTINCT categorie
    FROM v_ressources_source
    WHERE id_lot = v_lot;

    -- Une personne par clé normalisée.
    -- Les lignes sans email ont chacune leur propre clé.
    FOR personne IN (
        SELECT *
        FROM (
            SELECT u.*,
                   ROW_NUMBER() OVER (
                       PARTITION BY cle_personne
                       ORDER BY numero_ligne
                   ) AS rang_personne
            FROM v_usagers_source u
            WHERE id_lot = v_lot
        )
        WHERE rang_personne = 1
    ) LOOP
        INSERT INTO usager (
            nom, prenom, email_normalise, telephone, ville,
            date_inscription, id_site_rattachement
        )
        VALUES (
            personne.nom,
            personne.prenom,
            personne.email_normalise,
            personne.telephone,
            personne.ville,
            TO_DATE(personne.date_inscription, 'FXYYYY-MM-DD'),
            TO_NUMBER(personne.id_salle)
        )
        RETURNING id_usager INTO v_id_usager;

        INSERT INTO usager_source (id_lot, numero_ligne, id_usager)
        VALUES (v_lot, personne.numero_ligne, v_id_usager);
    END LOOP;

    -- Rattacher les autres lignes partageant le même email.
    INSERT INTO usager_source (id_lot, numero_ligne, id_usager)
    SELECT u.id_lot, u.numero_ligne, correspondance.id_usager
    FROM (
        SELECT id_lot, numero_ligne,
               MIN(numero_ligne) OVER (
                   PARTITION BY id_lot, cle_personne
               ) AS premiere_ligne
        FROM v_usagers_source
        WHERE id_lot = v_lot
    ) u
    JOIN usager_source correspondance
      ON correspondance.id_lot = u.id_lot
     AND correspondance.numero_ligne = u.premiere_ligne
    WHERE u.numero_ligne <> u.premiere_ligne;

    INSERT INTO ressource (
        id_ressource, libelle, id_categorie, id_site,
        debut, duree_minutes, capacite, prix_unitaire
    )
    SELECT TO_NUMBER(r.id_cours), r.libelle,
           c.id_categorie, TO_NUMBER(r.id_salle),
           r.debut, r.duree_minutes, r.capacite, r.prix_unitaire
    FROM v_ressources_source r
    JOIN categorie c ON c.libelle = r.categorie
    WHERE r.id_lot = v_lot;

    INSERT INTO groupe_operation (id_groupe)
    SELECT DISTINCT id_groupe
    FROM v_operations_valides
    WHERE id_lot = v_lot
      AND id_groupe IS NOT NULL;

    INSERT INTO operation (
        id_operation, id_usager, id_ressource,
        date_execution, nb_places, montant, statut, id_groupe
    )
    SELECT TO_NUMBER(o.id_reservation), correspondance.id_usager,
           TO_NUMBER(o.id_cours), o.date_reservation,
           o.nb_places, o.montant, o.statut, o.id_groupe
    FROM v_operations_valides o
    JOIN brut_usager source
      ON source.id_lot = o.id_lot
     AND source.id_adherent = o.id_adherent
    JOIN usager_source correspondance
      ON correspondance.id_lot = source.id_lot
     AND correspondance.numero_ligne = source.numero_ligne
    WHERE o.id_lot = v_lot;

    -- Vérifier que toutes les opérations valides sont chargées.
    SELECT COUNT(*) INTO v_attendu
    FROM v_operations_valides
    WHERE id_lot = v_lot;

    SELECT COUNT(*) INTO v_nombre FROM operation;

    IF v_nombre <> v_attendu THEN
        RAISE_APPLICATION_ERROR(
            -20042, 'Le nombre des opérations chargées diffère de la source.'
        );
    END IF;

    SELECT COUNT(*) INTO v_nombre FROM usager_source;

    SELECT COUNT(*) INTO v_attendu
    FROM brut_usager WHERE id_lot = v_lot;

    IF v_nombre <> v_attendu THEN
        RAISE_APPLICATION_ERROR(
            -20043, 'Certaines lignes adhérents ne sont pas rapprochées.'
        );
    END IF;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE(
        'SUCCES : tables métier chargées depuis le lot ' || v_lot
    );
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

SELECT 'SITE' AS table_name, COUNT(*) AS lignes FROM site
UNION ALL
SELECT 'USAGER', COUNT(*) FROM usager
UNION ALL
SELECT 'USAGER_SOURCE', COUNT(*) FROM usager_source
UNION ALL
SELECT 'RESSOURCE', COUNT(*) FROM ressource
UNION ALL
SELECT 'OPERATION', COUNT(*) FROM operation;

UNDEFINE lot_import
WHENEVER SQLERROR CONTINUE NONE