-- VERIFICATION SELECT UNIQUEMENT, apres creation autorisee.
-- SYSTEM / FREEPDB1 ; selectionner chaque SELECT puis Ctrl+Entree.
-- Les captures exactes et attendus sont dans docs/L6_distribution/guide_captures.md.

-- L6_E2_01 : existence, etat, stockage et PDB.
WITH comptes AS (
    SELECT 'L6_PARIS' AS nom FROM dual
    UNION ALL SELECT 'L6_VILLEURBANNE' FROM dual
    UNION ALL SELECT 'L6_VENISSIEUX' FROM dual
    UNION ALL SELECT 'L6_LYON' FROM dual
)
SELECT SYS_CONTEXT('USERENV', 'SESSION_USER') AS observateur,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       c.nom AS compte,
       NVL(u.account_status, 'ABSENT') AS etat,
       u.default_tablespace AS permanent,
       u.temporary_tablespace AS temporaire,
       NVL(q.max_bytes, 0) AS quota_users_octets
FROM comptes c
LEFT JOIN dba_users u ON u.username = c.nom
LEFT JOIN dba_ts_quotas q ON q.username = c.nom AND q.tablespace_name = 'USERS'
ORDER BY c.nom;

-- L6_E2_02 : droits directs, roles et privileges objets explicitement attribues.
WITH comptes AS (
    SELECT 'L6_PARIS' AS nom FROM dual
    UNION ALL SELECT 'L6_VILLEURBANNE' FROM dual
    UNION ALL SELECT 'L6_VENISSIEUX' FROM dual
    UNION ALL SELECT 'L6_LYON' FROM dual
)
SELECT SYS_CONTEXT('USERENV', 'SESSION_USER') AS observateur,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb,
       c.nom AS compte,
       (SELECT LISTAGG(p.privilege, ', ') WITHIN GROUP (ORDER BY p.privilege)
        FROM dba_sys_privs p WHERE p.grantee = c.nom) AS privileges_directs,
       (SELECT COUNT(*) FROM dba_sys_privs p
        WHERE p.grantee = c.nom AND p.admin_option = 'YES') AS delegations,
       (SELECT COUNT(*) FROM dba_role_privs r WHERE r.grantee = c.nom) AS roles,
       (SELECT COUNT(*) FROM dba_tab_privs t WHERE t.grantee = c.nom)
       + (SELECT COUNT(*) FROM dba_col_privs x WHERE x.grantee = c.nom)
           AS droits_objets_explicites
FROM comptes c
ORDER BY c.nom;
