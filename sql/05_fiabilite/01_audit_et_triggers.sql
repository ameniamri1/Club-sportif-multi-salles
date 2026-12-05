CREATE TABLE audit_operation (
    id_audit NUMBER(12) GENERATED ALWAYS AS IDENTITY,
    id_operation NUMBER(12) NOT NULL,
    type_action VARCHAR2(6 CHAR) NOT NULL,
    date_action TIMESTAMP(0) NOT NULL,
    utilisateur VARCHAR2(128 CHAR) NOT NULL,
    ancienne_ressource NUMBER(12),
    nouvelle_ressource NUMBER(12),
    ancienne_date_execution TIMESTAMP(0),
    nouvelle_date_execution TIMESTAMP(0),
    anciennes_places NUMBER(10),
    nouvelles_places NUMBER(10),
    ancien_montant NUMBER(14,2),
    nouveau_montant NUMBER(14,2),
    ancien_statut VARCHAR2(9 CHAR),
    nouveau_statut VARCHAR2(9 CHAR),
    ancien_groupe VARCHAR2(100 CHAR),
    nouveau_groupe VARCHAR2(100 CHAR),
    CONSTRAINT pk_audit_operation PRIMARY KEY (id_audit),
    CONSTRAINT ck_audit_type_action
        CHECK (type_action IN ('INSERT', 'UPDATE', 'DELETE'))
);

CREATE OR REPLACE TRIGGER trg_operation_rg13
BEFORE INSERT OR UPDATE OF id_ressource, date_execution ON operation
FOR EACH ROW
DECLARE
    v_debut ressource.debut%TYPE;
BEGIN
    SELECT debut
    INTO v_debut
    FROM ressource
    WHERE id_ressource = :NEW.id_ressource;

    IF :NEW.date_execution > v_debut THEN
        RAISE_APPLICATION_ERROR(
            -20013,
            'RG13 : la réservation ne peut pas être postérieure au début du cours.'
        );
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20014, 'RG13 : ressource inexistante.');
END;
/

CREATE OR REPLACE TRIGGER trg_ressource_debut_rg13
BEFORE UPDATE OF debut ON ressource
FOR EACH ROW
DECLARE
    v_nb_invalides NUMBER;
BEGIN
    SELECT COUNT(*)
    INTO v_nb_invalides
    FROM operation
    WHERE id_ressource = :OLD.id_ressource
      AND date_execution > :NEW.debut;

    IF v_nb_invalides > 0 THEN
        RAISE_APPLICATION_ERROR(
            -20015,
            'RG13 : cette modification rendrait des réservations invalides.'
        );
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_operation_audit
AFTER INSERT OR UPDATE OR DELETE ON operation
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO audit_operation (
            id_operation, type_action, date_action, utilisateur,
            nouvelle_ressource, nouvelle_date_execution, nouvelles_places,
            nouveau_montant, nouveau_statut, nouveau_groupe
        ) VALUES (
            :NEW.id_operation, 'INSERT', LOCALTIMESTAMP,
            SYS_CONTEXT('USERENV', 'SESSION_USER'),
            :NEW.id_ressource, :NEW.date_execution, :NEW.nb_places,
            :NEW.montant, :NEW.statut, :NEW.id_groupe
        );
    ELSIF UPDATING THEN
        INSERT INTO audit_operation (
            id_operation, type_action, date_action, utilisateur,
            ancienne_ressource, nouvelle_ressource,
            ancienne_date_execution, nouvelle_date_execution,
            anciennes_places, nouvelles_places,
            ancien_montant, nouveau_montant,
            ancien_statut, nouveau_statut,
            ancien_groupe, nouveau_groupe
        ) VALUES (
            :NEW.id_operation, 'UPDATE', LOCALTIMESTAMP,
            SYS_CONTEXT('USERENV', 'SESSION_USER'),
            :OLD.id_ressource, :NEW.id_ressource,
            :OLD.date_execution, :NEW.date_execution,
            :OLD.nb_places, :NEW.nb_places,
            :OLD.montant, :NEW.montant,
            :OLD.statut, :NEW.statut,
            :OLD.id_groupe, :NEW.id_groupe
        );
    ELSE
        INSERT INTO audit_operation (
            id_operation, type_action, date_action, utilisateur,
            ancienne_ressource, ancienne_date_execution, anciennes_places,
            ancien_montant, ancien_statut, ancien_groupe
        ) VALUES (
            :OLD.id_operation, 'DELETE', LOCALTIMESTAMP,
            SYS_CONTEXT('USERENV', 'SESSION_USER'),
            :OLD.id_ressource, :OLD.date_execution, :OLD.nb_places,
            :OLD.montant, :OLD.statut, :OLD.id_groupe
        );
    END IF;
END;
/