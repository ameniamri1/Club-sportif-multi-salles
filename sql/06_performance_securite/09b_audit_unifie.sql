-- À exécuter avec BDD-SYS, rôle SYSDBA.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

ALTER SESSION SET CONTAINER = FREEPDB1;

CREATE AUDIT POLICY l5_audit_lecture
ACTIONS
    SELECT ON PROJET_MULTISITE.v_stats_reservations_sec,
    SELECT ON PROJET_MULTISITE.v_usagers_email_masque,
    SELECT ON PROJET_MULTISITE.brut_usager,
    SELECT ON PROJET_MULTISITE.usager;

-- Auditer les opérations réussies et échouées du compte de test.
AUDIT POLICY l5_audit_lecture BY l5_lecture;

SELECT *
FROM audit_unified_enabled_policies
WHERE policy_name = 'L5_AUDIT_LECTURE';

WHENEVER SQLERROR CONTINUE NONE
