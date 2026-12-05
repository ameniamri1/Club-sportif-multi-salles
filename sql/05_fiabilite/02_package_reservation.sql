CREATE OR REPLACE PACKAGE pkg_reservation AS
    TYPE t_operation_saisie IS RECORD (
        id_operation   operation.id_operation%TYPE,
        id_usager      operation.id_usager%TYPE,
        id_ressource   operation.id_ressource%TYPE,
        date_execution operation.date_execution%TYPE,
        nb_places      operation.nb_places%TYPE,
        montant        operation.montant%TYPE,
        statut         operation.statut%TYPE
    );

    TYPE t_liste_operations IS TABLE OF t_operation_saisie
        INDEX BY PLS_INTEGER;

    PROCEDURE creer_groupe (
        p_id_groupe  IN groupe_operation.id_groupe%TYPE,
        p_operations IN t_liste_operations
    );
END pkg_reservation;
/

CREATE OR REPLACE PACKAGE BODY pkg_reservation AS

    TYPE t_ressources_map IS TABLE OF ressource.id_ressource%TYPE
        INDEX BY VARCHAR2(12);

    TYPE t_capacites_map IS TABLE OF ressource.capacite%TYPE
        INDEX BY VARCHAR2(12);

    TYPE t_debuts_map IS TABLE OF ressource.debut%TYPE
        INDEX BY VARCHAR2(12);

    PROCEDURE creer_groupe (
        p_id_groupe  IN groupe_operation.id_groupe%TYPE,
        p_operations IN t_liste_operations
    ) IS
        v_ressources t_ressources_map;
        v_capacites  t_capacites_map;
        v_debuts     t_debuts_map;
        v_index      PLS_INTEGER;
        v_cle        VARCHAR2(12);
        v_id_ressource ressource.id_ressource%TYPE;
        v_capacite   ressource.capacite%TYPE;
        v_debut      ressource.debut%TYPE;
        v_existantes NUMBER;
        v_demandees  NUMBER;
        v_nb_groupes NUMBER;
    BEGIN
        SAVEPOINT sp_creer_groupe;

        IF p_id_groupe IS NULL THEN
            RAISE_APPLICATION_ERROR(-20100, 'L''identifiant du groupe est obligatoire.');
        END IF;

        IF p_operations.COUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20101, 'Le groupe doit contenir au moins une opération.');
        END IF;

        SELECT COUNT(*)
        INTO v_nb_groupes
        FROM groupe_operation
        WHERE id_groupe = p_id_groupe;

        IF v_nb_groupes > 0 THEN
            RAISE_APPLICATION_ERROR(-20102, 'Cet identifiant de groupe existe déjà.');
        END IF;

        -- Vérifier les valeurs et relever les ressources concernées.
        v_index := p_operations.FIRST;

        WHILE v_index IS NOT NULL LOOP
            IF p_operations(v_index).id_operation IS NULL
               OR p_operations(v_index).id_usager IS NULL
               OR p_operations(v_index).id_ressource IS NULL
               OR p_operations(v_index).date_execution IS NULL
               OR p_operations(v_index).nb_places IS NULL
               OR p_operations(v_index).montant IS NULL
               OR p_operations(v_index).statut IS NULL
            THEN
                RAISE_APPLICATION_ERROR(-20103, 'Une opération contient un champ obligatoire manquant.');
            END IF;

            IF p_operations(v_index).nb_places <= 0
               OR p_operations(v_index).montant < 0
               OR p_operations(v_index).statut NOT IN ('CONFIRMEE', 'ANNULEE')
            THEN
                RAISE_APPLICATION_ERROR(-20104, 'Une opération ne respecte pas ses contraintes métier.');
            END IF;

            v_cle := TO_CHAR(p_operations(v_index).id_ressource, 'FM000000000000');

            IF NOT v_ressources.EXISTS(v_cle) THEN
                v_ressources(v_cle) := p_operations(v_index).id_ressource;
            END IF;

            v_index := p_operations.NEXT(v_index);
        END LOOP;

        -- Verrouiller les ressources dans un ordre stable pour limiter les interblocages.
        v_cle := v_ressources.FIRST;

        WHILE v_cle IS NOT NULL LOOP
            BEGIN
                SELECT debut, capacite
                INTO v_debut, v_capacite
                FROM ressource
                WHERE id_ressource = v_ressources(v_cle)
                FOR UPDATE;
            EXCEPTION
                WHEN NO_DATA_FOUND THEN
                    RAISE_APPLICATION_ERROR(-20105, 'Une ressource du groupe est introuvable.');
            END;

            v_debuts(v_cle) := v_debut;
            v_capacites(v_cle) := v_capacite;

            v_cle := v_ressources.NEXT(v_cle);
        END LOOP;

        -- Vérifier la date et la capacité pour chaque ressource.
        v_cle := v_ressources.FIRST;

        WHILE v_cle IS NOT NULL LOOP
            v_id_ressource := v_ressources(v_cle);
            v_demandees := 0;

            v_index := p_operations.FIRST;
            WHILE v_index IS NOT NULL LOOP
                IF p_operations(v_index).id_ressource = v_id_ressource THEN
                    IF p_operations(v_index).date_execution > v_debuts(v_cle) THEN
                        RAISE_APPLICATION_ERROR(
                            -20106,
                            'RG13 : une réservation est postérieure au début du cours.'
                        );
                    END IF;

                    IF p_operations(v_index).statut = 'CONFIRMEE' THEN
                        v_demandees := v_demandees + p_operations(v_index).nb_places;
                    END IF;
                END IF;

                v_index := p_operations.NEXT(v_index);
            END LOOP;

            SELECT NVL(SUM(o.nb_places), 0)
            INTO v_existantes
            FROM operation o
            JOIN ressource r ON r.id_ressource = o.id_ressource
            WHERE o.id_ressource = v_id_ressource
              AND o.statut = 'CONFIRMEE'
              AND o.montant >= 0
              AND o.date_execution <= r.debut;

            IF v_existantes + v_demandees > v_capacites(v_cle) THEN
                RAISE_APPLICATION_ERROR(
                    -20107,
                    'La capacité du cours serait dépassée ; le groupe est refusé.'
                );
            END IF;

            v_cle := v_ressources.NEXT(v_cle);
        END LOOP;

        -- Insérer le groupe puis toutes ses opérations.
        INSERT INTO groupe_operation (id_groupe)
        VALUES (p_id_groupe);

        v_index := p_operations.FIRST;
        WHILE v_index IS NOT NULL LOOP
            INSERT INTO operation (
                id_operation, id_usager, id_ressource, date_execution,
                nb_places, montant, statut, id_groupe
            ) VALUES (
                p_operations(v_index).id_operation,
                p_operations(v_index).id_usager,
                p_operations(v_index).id_ressource,
                p_operations(v_index).date_execution,
                p_operations(v_index).nb_places,
                p_operations(v_index).montant,
                p_operations(v_index).statut,
                p_id_groupe
            );

            v_index := p_operations.NEXT(v_index);
        END LOOP;

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK TO sp_creer_groupe;
            RAISE;
    END creer_groupe;

END pkg_reservation;
/