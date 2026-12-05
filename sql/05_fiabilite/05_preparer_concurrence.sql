SET SERVEROUTPUT ON
SET AUTOCOMMIT OFF
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

DECLARE
    v_categorie NUMBER;
    v_site_a NUMBER;
    v_site_b NUMBER;
    v_nombre NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_nombre
    FROM ressource
    WHERE id_ressource IN (900000001, 900000002);

    IF v_nombre <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20980, 'Les cours de test existent déjà : ne pas les recréer.'
        );
    END IF;

    SELECT COUNT(*) INTO v_nombre
    FROM operation
    WHERE id_operation BETWEEN 900000101 AND 900000104;

    IF v_nombre <> 0 THEN
        RAISE_APPLICATION_ERROR(
            -20981, 'Identifiants de réservation de test déjà utilisés.'
        );
    END IF;

    SELECT MIN(id_categorie) INTO v_categorie FROM categorie;
    SELECT MIN(id_site) INTO v_site_a
    FROM site WHERE type_site = 'SITE';

    SELECT MIN(id_site) INTO v_site_b
    FROM site WHERE type_site = 'SITE' AND id_site > v_site_a;

    IF v_categorie IS NULL OR v_site_a IS NULL OR v_site_b IS NULL THEN
        RAISE_APPLICATION_ERROR(-20982, 'Catégorie ou salles absentes.');
    END IF;

    INSERT INTO ressource (
        id_ressource, libelle, id_categorie, id_site,
        debut, duree_minutes, capacite, prix_unitaire
    ) VALUES (
        900000001, 'TEST L4 concurrence salle A',
        v_categorie, v_site_a,
        TIMESTAMP '2030-01-15 10:00:00', 60, 1, 10
    );

    INSERT INTO ressource (
        id_ressource, libelle, id_categorie, id_site,
        debut, duree_minutes, capacite, prix_unitaire
    ) VALUES (
        900000002, 'TEST L4 concurrence salle B',
        v_categorie, v_site_b,
        TIMESTAMP '2030-01-15 11:00:00', 60, 1, 10
    );

    COMMIT;
    DBMS_OUTPUT.PUT_LINE(
        'PREPARATION OK : deux cours multisites, capacité 1 chacun.'
    );
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

SELECT r.id_ressource, r.id_site, r.capacite,
       NVL(SUM(CASE WHEN o.statut = 'CONFIRMEE'
                    THEN o.nb_places ELSE 0 END), 0) AS places_occupees
FROM ressource r
LEFT JOIN operation o ON o.id_ressource = r.id_ressource
WHERE r.id_ressource IN (900000001, 900000002)
GROUP BY r.id_ressource, r.id_site, r.capacite
ORDER BY r.id_ressource;

WHENEVER SQLERROR CONTINUE NONE