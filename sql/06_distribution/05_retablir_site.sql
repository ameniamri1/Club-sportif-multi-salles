-- Sur le même kit de test, SYSTEM / FREEPDB1.
-- Vérifier ensuite les vues globales depuis une nouvelle session L6_PARIS.
WHENEVER SQLERROR EXIT SQL.SQLCODE
GRANT CREATE SESSION TO L6_VILLEURBANNE;
WHENEVER SQLERROR CONTINUE NONE
