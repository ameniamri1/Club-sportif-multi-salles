# Rejouer le projet sur un kit neuf

Utiliser une instance Oracle de test avec le service `FREEPDB1`, un compte d’administration et un schéma propriétaire neuf nommé `PROJET_MULTISITE` pour les scripts L5. Les quatre CSV sont déjà encodés en UTF-8. Les scripts Oracle s’exécutent en mode script avec F5 dans SQL Developer. Pour SQL*Plus, se placer dans le dossier du script avant de l’appeler. Les paramètres du kit se saisissent à l’exécution.

| Étape | Connexion et ordre | Résultat à vérifier |
| --- | --- | --- |
| L1 | Propriétaire. Dans `sql/01_schema`, lancer `create_tables.sql`, puis `constraints.sql`. | Tables et contraintes créées. |
| L2, import | Propriétaire. Ouvrir directement `sql/02_import/generated/charger_tout.sql`. Noter l’ID après `SUCCES`. Exécuter `verify_import.sql`, puis `validate_data.sql` avec cet ID. | 4 salles, 20 467 lignes d’usagers, 28 571 cours et 365 069 opérations. |
| L2, requêtes | Propriétaire. Dans `sql/03_queries`, lancer `controles_C1_C9.sql`, puis `requetes_metier.sql`. | Les valeurs correspondent au [tableau C1–C9](L2_chargement_sql/resultats_controles.md). Les captures de contrôle montrent la requête, le résultat et l’identité de la connexion. |
| L3 | Propriétaire. Dans `sql/04_denormalisation`, exécuter `operations_a_plat.sql`, `denormalisation.sql`, puis `mesurer_denormalisation.sql`. Produire le CSV avec `python run/generer_operations_a_plat.py` si nécessaire. | 365 069 opérations à plat et 364 516 opérations valides dans chacune des copies. Égalité des résultats de Q06. |
| L4 | Propriétaire. Dans `sql/05_fiabilite`, exécuter `00` à `04` dans l’ordre. Utiliser deux sessions réelles pour `05` à `09`, selon le [scénario](L4_fiabilite/concurrence.md). | Tests du package et du journal. Sans verrou, dépassement observé. Avec verrou, attente puis ORA-20107 pour le groupe refusé. |
| L5, performance | SYSDBA pour `00_preparer_acces.sql`, puis propriétaire. Lancer `01`, `02` et `07` avant tout index ou vue matérialisée. Puis `03`, `04`, `05`, `06` et `08` dans `sql/06_performance_securite`. | Trois résultats et plans réels dans les deux états. Relever buffers et lectures physiques lorsqu’elles sont affichées. |
| L5, accès | Propriétaire pour `09_securite_roles_vues.sql`, SYSDBA pour `09b_audit_unifie.sql`, puis `L5_LECTURE` pour `10_verifier_securite.sql`. | Vues permises et tables directes refusées. Vérifier les traces avec SYSDBA. |
| L6, Oracle | Créer les comptes E2. Lancer `01_fragmenter.sql` sous SYSTEM, puis `02_liens_et_vues.sql` et `03_verifier_distribution.sql` sous L6_PARIS. Tester l’arrêt et la reprise avec `04` et `05` en suivant le [scénario](L6_distribution/rejeu_oracle.md). | Trois fragments et vues globales via liens privés. 28 571 cours et 364 516 opérations uniques avant et après reprise. |
| L6/L7, NoSQL | Depuis la racine, suivre le [guide MongoDB](L6_distribution/guide_mongodb.md) puis le [guide NoSQL](L7_nosql/guide_execution.md). | Catalogue réparti, panne et reprise du shard, expiration de la session Redis et déconnexion. |

Un résultat d’exécution se conserve dans `preuves/` avec le lot et l’environnement. Une erreur de script, notamment `SP2-0310`, invalide l’étape même si le client SQL*Plus rend la main. Après un échec au milieu d’un DDL, examiner les objets effectivement créés avant toute relance.

## Rejeu du 13 décembre 2026

Oracle Free a été démarré dans un conteneur neuf avec le service FREEPDB1 et le schéma PROJET_MULTISITE. Le premier import depuis la racine SQL*Plus a échoué avec SP2-0310 avant chargement. Le lancement direct depuis le dossier généré a validé le lot 1. Les scripts L1 à L4 ont ensuite produit les résultats attendus, dont les neuf contrôles, les deux copies L3 identiques, les six tests du package et le scénario de concurrence à deux sessions.

L5 a été rejoué avant et après optimisation. L’activation de SQLBLANKLINES dans les scripts de plan a corrigé une interruption du SELECT multiligne dans SQL*Plus. Les plans réels, leurs buffers et les accès autorisés/refusés figurent dans `oracle_l5.txt`. Le passage optimisé supplémentaire de `oracle_l5_lectures.txt` mesure zéro lecture physique sur chacun des trois curseurs avec cache sollicité.

Pour L6, SQL*Plus attend un terminal interactif pour les invites HIDE. Le rejeu automatisé a utilisé des copies temporaires des deux scripts concernés sans HIDE et des secrets éphémères. Les trois fragments ont restitué 364 516 opérations distinctes. Le lien Villeurbanne a renvoyé ORA-01045 pendant la coupure simulée. Lyon a continué à restituer 167 179 opérations, et les totaux ont été retrouvés après reprise.

Le laboratoire MongoDB et Redis a également été relancé sur des volumes neufs. Le chargement et la comparaison de 28 571 documents, la reprise après arrêt d’un shard et l’expiration et la déconnexion Redis sont consignés dans les sorties. Les preuves du rejeu se trouvent dans [preuves/rejeu_kit_neuf](../preuves/rejeu_kit_neuf/).
