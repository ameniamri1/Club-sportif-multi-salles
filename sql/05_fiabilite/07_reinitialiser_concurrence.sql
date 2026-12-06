SET AUTOCOMMIT OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

-- Retirer uniquement les réservations des deux groupes de démonstration.
DELETE FROM operation
WHERE id_groupe IN ('L4_CONC_SANS_A', 'L4_CONC_SANS_B')
  AND id_ressource IN (900000001, 900000002);

DELETE FROM groupe_operation
WHERE id_groupe IN ('L4_CONC_SANS_A', 'L4_CONC_SANS_B');

COMMIT;

-- Les cours de test restent disponibles pour le scénario corrigé.
SELECT r.id_ressource, r.capacite,
       NVL(SUM(CASE WHEN o.statut = 'CONFIRMEE'
                    THEN o.nb_places ELSE 0 END), 0) AS places_occupees
FROM ressource r
LEFT JOIN operation o ON o.id_ressource = r.id_ressource
WHERE r.id_ressource IN (900000001, 900000002)
GROUP BY r.id_ressource, r.capacite
ORDER BY r.id_ressource;

WHENEVER SQLERROR CONTINUE NONE