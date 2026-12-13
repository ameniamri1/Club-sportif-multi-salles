# Fragments Oracle et panne simulée

L’expérience utilise quatre schémas dans une seule PDB. Le propriétaire métier reste la référence d’écriture. Chaque salle reçoit les cours de son site et les opérations valides de ces cours. Paris conserve les deux référentiels et permet de consulter les fragments au moyen de trois liens privés. Les vues globales sont en lecture seule. La vue des opérations exclut l’identifiant d’adhérent.

1. Charger les tables métier avec le script L4, puis arrêter les écritures pendant la copie.
2. Créer les comptes E2 sur une instance de test dédiée. Exécuter `01_fragmenter.sql` sous SYSTEM.
3. Comme L6_PARIS, exécuter `02_liens_et_vues.sql` et saisir les secrets des trois comptes de salle. Sur un kit à PDB unique, le service est généralement `//localhost:1521/FREEPDB1` vu depuis le serveur Oracle.
4. Exécuter `03_verifier_distribution.sql` sous L6_PARIS. La somme des fragments doit donner 28 571 cours et 364 516 opérations valides, avec autant d’identifiants distincts.
5. Fermer la connexion L6_PARIS pour libérer les sessions ouvertes par les liens. Exécuter `04_simuler_panne.sql` comme SYSTEM. Depuis une nouvelle connexion L6_PARIS, relancer les mêmes requêtes. Les vues globales doivent signaler l’indisponibilité du lien et la requête directe vers Lyon doit rester disponible.
6. Exécuter `05_retablir_site.sql` comme SYSTEM, puis vérifier depuis une troisième connexion L6_PARIS que les effectifs reviennent à leur niveau initial.

Le scénario simule l’indisponibilité du chemin Oracle de Villeurbanne en retirant temporairement son droit de connexion. Il démontre l’échec explicite de la lecture globale, le maintien d’un accès au fragment de Lyon et la reprise avec le même contenu. Les schémas partagent le serveur et son stockage, de sorte qu’une panne de l’instance affecterait les trois salles. Les données sont des instantanés destinés à l’expérience et leur rafraîchissement dépend d’une nouvelle copie contrôlée.

## Résultats du 13 décembre 2026

| Fragment | Cours | Opérations valides |
| --- | ---: | ---: |
| Villeurbanne | 6 318 | 81 657 |
| Vénissieux | 9 042 | 115 680 |
| Lyon | 13 211 | 167 179 |
| Total | 28 571 | 364 516 |

Avant la panne et après la reprise, les effectifs et les nombres d’identifiants distincts coïncident. Pendant la panne, Oracle renvoie ORA-01045 et identifie le lien L6_VILLEURBANNE avec ORA-02063. La lecture directe du fragment Lyon renvoie encore 167 179 lignes. [Sortie du rejeu Oracle L6](../../preuves/rejeu_kit_neuf/oracle_l6.txt).

## CAP et PACELC

| Composant | Pendant une coupure | Hors coupure |
| --- | --- | --- |
| Oracle, quatre schémas dans la même PDB | La consultation globale échoue quand un lien manque. La maquette ne met pas en jeu de réplication entre sites indépendants. | La référence d’écriture applique les transactions locales Oracle. Le reporting lit une copie par liens et sa fraîcheur dépend du chargement. |
| MongoDB, deux shards avec un membre chacun | La lecture du shard indisponible échoue explicitement, tandis qu’une lecture ciblée sur l’autre shard peut réussir. Pour la lecture globale, la complétude prime sur la disponibilité. | Une lecture par identifiant minimise le nombre de shards contactés. Le laboratoire ne mesure pas un arbitrage latence/cohérence entre répliques. |
| Redis, une instance temporaire | Une perte de l’instance rend les sessions indisponibles. L’utilisateur doit se reconnecter. | Accès clé-valeur avec expiration. Une seule instance, donc aucun arbitrage de réplication PACELC mesuré. |
