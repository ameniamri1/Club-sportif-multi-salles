-- Index pour accélérer les jointures des requêtes Q03 et Q04.
-- À créer après le chargement des tables brutes.

CREATE INDEX ix_bu_lot_adherent
    ON brut_usager (id_lot, id_adherent);

CREATE INDEX ix_bo_lot_adherent_cours
    ON brut_operation (id_lot, id_adherent, id_cours);

CREATE INDEX ix_bo_lot_cours_adherent
    ON brut_operation (id_lot, id_cours, id_adherent);

CREATE INDEX ix_br_lot_cours
    ON brut_ressource (id_lot, id_cours);

CREATE INDEX ix_bs_lot_salle_role
    ON brut_salle (id_lot, id_salle, role);