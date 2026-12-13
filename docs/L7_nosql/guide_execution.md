# L7 — MongoDB et Redis

## État au 1er décembre 2026

Les deux moteurs ont été exécutés sur les données du groupe dans un laboratoire
Docker dédié. MongoDB sert le catalogue des cours ; Redis démontre le stockage
d'une session temporaire. Il s'agit de scripts de démonstration, sans application
Web ni authentification de production. La contrainte supplémentaire du groupe
n'a pas encore été communiquée : les choix devront être revus lorsqu'elle sera connue.

Les objets Oracle L1–L5 et les travaux L6 existants ne sont pas modifiés par ces
scripts. Le catalogue est une projection reconstruisible du CSV ; il n'enregistre
pas de réservation et sa capacité n'est pas un nombre de places disponibles.

## Besoins et modèles

| Moteur | Besoin réel de la plateforme | Données et accès |
| --- | --- | --- |
| MongoDB | Consulter un cours et rechercher les cours d'une salle par catégorie et période | Un document par cours ; détail par `_id` ; filtre `id_salle`, `categorie`, `debut_local` |
| Redis | Retrouver la session temporaire d'un adhérent et l'invalider à la déconnexion | Clé opaque de session ; valeur limitée à un identifiant interne et une salle ; expiration atomique avec `SET ... EX ... NX` |

MongoDB reprend les 28 571 cours, sans nom, email, téléphone ni historique
d'adhérent. Les prix sont importés en Decimal128. `debut_local` conserve la date
civile source au format ISO, sans inventer de fuseau : les comparaisons par période
utilisent ce format uniforme. Ce champ ne convient pas à un TTL ni à une conversion
UTC implicite.

Redis utilise des identifiants fictifs de démonstration et des clés différentes à
chaque exécution. Le TTL de trois secondes accélère le test ; une durée de session
réelle reste à définir. Aucun mot de passe ni jeton d'authentification réel n'est
stocké dans ces preuves. Le script ne réalise pas lui-même l'authentification d'un adhérent.

## Installation et premier chargement

Prérequis : Docker Desktop actif, Docker Compose, Python 3 et PowerShell.
Le générateur et le vérificateur Python utilisent uniquement la bibliothèque standard.
Les commandes suivantes se lancent depuis la racine du dépôt :

```powershell
python run/generer_catalogue_mongodb.py
powershell -NoProfile -ExecutionPolicy Bypass -File run/demarrer_nosql.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File run/charger_mongodb.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File run/verifier_sessions_redis.ps1
```

Le Compose se trouve dans `nosql/compose.yaml`. Ses conteneurs commencent par
`g08-`, ses volumes et son réseau appartiennent au projet `groupe08-nosql`.
Aucun port n'est publié : les scripts passent par `docker exec`. Le laboratoire
n'active pas TLS ni des comptes applicatifs ; son réseau local isolé ne constitue
pas une configuration de production. Les tags d'image sont `mongo:8.0` et `redis:8` ;
relever la version effective lors de chaque reproduction.

Le générateur refuse un dossier de sortie déjà présent et le chargeur refuse une
base dédiée déjà utilisée. En cas d'échec partiel, examiner l'état ; aucun script
ne supprime automatiquement une collection ou un volume. Sur le laboratoire déjà
chargé, relancer les lectures sans réimporter :

```powershell
docker exec g08-mongos mongosh --quiet --file /tmp/g08-verifier.js
powershell -NoProfile -ExecutionPolicy Bypass -File run/verifier_sessions_redis.ps1
```

Les fichiers `/tmp/g08-*.js` sont copiés par le chargeur. Si le routeur est recréé,
recopier `nosql/mongodb/02_verifier.js` dans `g08-mongos:/tmp/g08-verifier.js`.
Les données MongoDB restent dans trois volumes persistants. Redis est volontairement
éphémère, sans RDB ni AOF : un redémarrage impose une nouvelle connexion des adhérents.

## Résultats réellement observés

| Vérification | Résultat du 1er décembre 2026 |
| --- | --- |
| Version MongoDB | 8.0.34 |
| Catalogue | 28 571 documents ; comparaison de tous les champs avec l'export : aucun écart |
| Salles 2 / 3 / 4 | 6 318 / 9 042 / 13 211 cours |
| Shards 1 / 2 | 14 067 / 14 504 documents |
| Détail du cours 1 | `SINGLE_SHARD`, un document et une clé examinés |
| Recherche yoga, salle 2, janvier | Index composé utilisé sur les deux shards, `SHARD_MERGE_SORT` |
| Sessions Redis | TTL initial observé : 3 s ; après 4 s, `EXISTS = 0` |
| Déconnexion Redis | `DEL = 1`, puis `EXISTS = 0` |

Les temps MongoDB affichés à 0 ms n'établissent aucun gain de performance ;
la résolution et ce passage unique ne suffisent pas à comparer des moteurs.
Le plan distribué de la recherche remonte les statistiques des deux shards ;
la requête applicative applique une limite globale de dix résultats.

Preuves : [bilan CSV](../../preuves/L6_distribution/mongodb/bilan_csv.json),
[requêtes et plans MongoDB](../../preuves/L6_distribution/mongodb/mongodb_verification.txt),
[comparaison de contenu](../../preuves/L6_distribution/mongodb/comparaison_contenu.txt),
[sessions Redis](../../preuves/L7_nosql/redis_sessions.txt).
Le rapport reprend les sorties du rejeu sous forme de fiches illustrées pour la [panne MongoDB](../../preuves/rejeu_kit_neuf/L6_mongodb.png) et les [sessions Redis](../../preuves/rejeu_kit_neuf/L7_redis.png).

## Panne et reprise MongoDB

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File run/verifier_panne_mongodb.ps1
```

Le script vérifie l'état initial, arrête uniquement `g08-mongo-shard1`, constate
l'échec d'une lecture globale et vérifie une lecture directe de l'autre shard.
Il redémarre le premier shard dans un bloc `finally`, puis compare à nouveau les
28 571 documents, champ par champ. Aucun volume n'est supprimé.

Résultat observé : erreur **50 / MaxTimeMSExpired**, « Encountered non-retryable
error during query :: caused by :: operation exceeded time limit ». L'autre shard
reste lisible avec 14 504 documents ; après reprise, aucun écart de contenu.
La [sortie complète](../../preuves/L6_distribution/mongodb/mongodb_panne_reprise.txt) est conservée.
Cette expérience démontre une panne MongoDB ; la panne Oracle demandée pour la
fragmentation relationnelle reste un travail distinct de L6.

## Conservation et accès

Le catalogue ne contient pas de données d'adhérents. Il est reconstruit explicitement
depuis le CSV ; aucun mécanisme de synchronisation automatique avec Oracle n'est
implémenté. Une modification de cours doit entraîner une republication contrôlée.
La lecture de disponibilité et l'écriture d'une réservation doivent passer par le
chemin transactionnel Oracle défini avec L4.

Un identifiant de session lié à un adhérent reste une donnée personnelle. Pour une
application réelle, générer un jeton imprévisible côté serveur, limiter les accès
Redis au service de session, chiffrer les échanges et fixer la conservation avec
l'équipe. La déconnexion supprime la clé ; l'effacement d'un adhérent doit révoquer
toutes ses sessions, ce qui nécessitera un index des sessions par adhérent ou un
mécanisme de révocation. Ce traitement collectif n'est pas couvert par le test.
Le laboratoire n'a pas de répliques Redis ni de sauvegardes de sessions. Toute
future sauvegarde ou réplication devra intégrer l'effacement. Tous les services
créés ici tournent sur l'ordinateur local, sans transfert cloud.

## Arrêter le laboratoire

```powershell
docker compose -f nosql/compose.yaml stop
```

Pour reprendre, relancer `demarrer_nosql.ps1`, puis les vérifications, sans
réimporter le catalogue. Le script de démarrage a aussi été rejoué lors de la reprise.

## Sources techniques

- [MongoDB — choix de clé](https://www.mongodb.com/docs/manual/core/sharding-choose-a-shard-key/).
- [MongoDB — import](https://www.mongodb.com/docs/database-tools/mongoimport/).
- [MongoDB — plans d'exécution](https://www.mongodb.com/docs/manual/reference/explain-results/).
- [Redis — SET et expiration](https://redis.io/docs/latest/commands/set/),
  [TTL](https://redis.io/docs/latest/commands/ttl/).
