-- TEST DE REFUS EN LECTURE UNIQUEMENT, apres creation autorisee.
-- Ouvrir une nouvelle feuille pour eviter le contexte du script de creation.
-- Preparation : depuis SYSTEM, verifier l'existence de AMENI.USAGER (guide).
-- Test : L6_PARIS / FREEPDB1 ; F5 pour afficher identite puis erreur ensemble.
-- Attendu non observe : ORA-00942 sur AMENI.USAGER si aucun droit d'acces.
-- Ne pas attribuer de privilege pour obtenir un resultat.
SELECT USER AS utilisateur,
       SYS_CONTEXT('USERENV', 'CURRENT_SCHEMA') AS schema_courant,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS pdb
FROM dual;

SELECT COUNT(*) AS lecture_non_autorisee
FROM ameni.usager;
