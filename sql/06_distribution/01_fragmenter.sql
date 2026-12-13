-- SYSTEM dans FREEPDB1, après E2 et le chargement métier L4. Lancer avec F5.
-- Installation neuve des fragments. Le schéma source reste la référence d'écriture.
SET DEFINE ON
SET VERIFY OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ACCEPT proprietaire CHAR DEFAULT PROJET_MULTISITE PROMPT 'Schéma métier source [PROJET_MULTISITE] : '

DECLARE
    v_source VARCHAR2(128) := DBMS_ASSERT.SIMPLE_SQL_NAME(UPPER('&proprietaire'));
    v_sens NUMBER;
    v_total NUMBER;
    v_nombre NUMBER;
    TYPE t_schemas IS VARRAY(3) OF VARCHAR2(30);
    v_schemas t_schemas := t_schemas('L6_VILLEURBANNE', 'L6_VENISSIEUX', 'L6_LYON');
BEGIN
    IF USER <> 'SYSTEM' OR SYS_CONTEXT('USERENV', 'CON_NAME') <> 'FREEPDB1' THEN
        RAISE_APPLICATION_ERROR(-20601, 'Utiliser SYSTEM dans FREEPDB1.');
    END IF;
    SELECT COUNT(*) INTO v_nombre FROM dba_users
    WHERE username IN ('L6_PARIS', 'L6_VILLEURBANNE', 'L6_VENISSIEUX', 'L6_LYON');
    IF v_nombre <> 4 THEN
        RAISE_APPLICATION_ERROR(-20602, 'Créer les quatre comptes E2 avant le chargement.');
    END IF;
    SELECT COUNT(*) INTO v_nombre FROM dba_objects
    WHERE owner IN ('L6_PARIS', 'L6_VILLEURBANNE', 'L6_VENISSIEUX', 'L6_LYON')
      AND object_name IN ('RESSOURCE', 'OPERATION', 'SITE', 'CATEGORIE',
                         'V_RESSOURCES_GLOBALES', 'V_OPERATIONS_GLOBALES');
    IF v_nombre <> 0 THEN
        RAISE_APPLICATION_ERROR(-20603, 'Des objets L6 existent déjà.');
    END IF;
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || v_source || '.ressource WHERE id_site NOT IN (2,3,4)'
        INTO v_sens;
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || v_source || '.operation' INTO v_total;
    IF v_sens <> 0 OR v_total <> 364516 THEN
        RAISE_APPLICATION_ERROR(-20604, 'Vérifier le chargement du lot métier avant de fragmenter.');
    END IF;

    -- Chaque CTAS est un DDL. Mettre les écritures métier en pause pendant la copie.
    EXECUTE IMMEDIATE 'ALTER USER L6_PARIS QUOTA 8M ON USERS';
    EXECUTE IMMEDIATE 'GRANT CREATE DATABASE LINK, CREATE VIEW TO L6_PARIS';
    EXECUTE IMMEDIATE 'CREATE TABLE l6_paris.site AS SELECT * FROM ' || v_source || '.site';
    EXECUTE IMMEDIATE 'ALTER TABLE l6_paris.site ADD CONSTRAINT pk_l6_site PRIMARY KEY (id_site)';
    EXECUTE IMMEDIATE 'CREATE TABLE l6_paris.categorie AS SELECT * FROM ' || v_source || '.categorie';
    EXECUTE IMMEDIATE 'ALTER TABLE l6_paris.categorie ADD CONSTRAINT pk_l6_cat PRIMARY KEY (id_categorie)';

    FOR i IN 1 .. v_schemas.COUNT LOOP
        DECLARE
            v_schema VARCHAR2(30) := v_schemas(i);
            v_site VARCHAR2(1) := TO_CHAR(i + 1);
        BEGIN
            EXECUTE IMMEDIATE 'ALTER USER ' || v_schema || ' QUOTA 128M ON USERS';
            EXECUTE IMMEDIATE 'CREATE TABLE ' || v_schema || '.ressource AS SELECT * FROM '
                || v_source || '.ressource WHERE id_site = ' || v_site;
            EXECUTE IMMEDIATE 'ALTER TABLE ' || v_schema || '.ressource ADD ('
                || 'CONSTRAINT pk_l6_res PRIMARY KEY (id_ressource), '
                || 'CONSTRAINT ck_l6_site CHECK (id_site IS NOT NULL AND id_site = ' || v_site || '))';
            EXECUTE IMMEDIATE 'CREATE TABLE ' || v_schema || '.operation AS SELECT o.* FROM '
                || v_source || '.operation o JOIN ' || v_schema || '.ressource r '
                || 'ON r.id_ressource = o.id_ressource';
            EXECUTE IMMEDIATE 'ALTER TABLE ' || v_schema || '.operation ADD ('
                || 'CONSTRAINT pk_l6_ope PRIMARY KEY (id_operation), '
                || 'CONSTRAINT fk_l6_ope_res FOREIGN KEY (id_ressource) REFERENCES '
                || v_schema || '.ressource (id_ressource))';
        END;
    END LOOP;
END;
/
UNDEFINE proprietaire
WHENEVER SQLERROR CONTINUE NONE
