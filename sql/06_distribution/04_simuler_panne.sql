-- Uniquement dans le kit local de test, SYSTEM / FREEPDB1.
-- Fermer la session L6_PARIS avant ce script pour fermer les liens existants.
-- Le test coupe les nouvelles connexions du lien Villeurbanne.
WHENEVER SQLERROR EXIT SQL.SQLCODE
REVOKE CREATE SESSION FROM L6_VILLEURBANNE;
WHENEVER SQLERROR CONTINUE NONE
