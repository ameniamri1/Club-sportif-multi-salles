# L6 — Exécuter le laboratoire MongoDB

## Premier chargement

Prérequis : Docker Desktop avec Compose, Python 3 et PowerShell. Depuis la racine
du dépôt, exécuter dans l'ordre :

```powershell
python run/generer_catalogue_mongodb.py
powershell -NoProfile -ExecutionPolicy Bypass -File run/demarrer_nosql.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File run/charger_mongodb.ps1
```

Le générateur refuse un dossier de sortie déjà présent et le chargeur refuse une
base déjà utilisée. Sur l'installation déjà chargée, relancer seulement :

```powershell
docker exec g08-mongos mongosh --quiet --file /tmp/g08-verifier.js
powershell -NoProfile -ExecutionPolicy Bypass -File run/verifier_panne_mongodb.ps1
```

Les scripts JavaScript sont copiés dans le routeur par le chargeur. Si le routeur
est recréé, recopier `nosql/mongodb/02_verifier.js` dans
`g08-mongos:/tmp/g08-verifier.js`. Les volumes MongoDB restent persistants.

## Modèle et résultats

Un document représente un cours, sans données personnelles d'adhérent. Les prix
sont des Decimal128 ; `debut_local` conserve la date civile source ISO sans
conversion implicite en UTC. La capacité du cours ne mesure pas sa disponibilité.
Le catalogue ne permet pas de réserver ; les réservations restent du ressort d'Oracle.

MongoDB 8.0.34 : 28 571 cours, dont 6 318 à Villeurbanne, 9 042 à Vénissieux et
13 211 à Lyon. Les deux shards stockent 14 067 et 14 504 documents. L'export est
comparé à tous les champs de la génération CSV, sans écart. Le détail d'un cours
cible un shard ; la recherche salle/catégorie/période interroge les deux shards
avec un index composé. Les temps affichés à 0 ms ne prouvent aucun gain de performance.

Le test de panne arrête uniquement `g08-mongo-shard1`, constate l'erreur globale
50 / `MaxTimeMSExpired`, vérifie que le second shard reste lisible et redémarre le
premier dans un bloc `finally`. Après reprise, le contenu est à nouveau comparé
intégralement. Cela ne remplace pas le test de panne Oracle.

Preuves : [bilan CSV](../../preuves/L6_distribution/mongodb/bilan_csv.json),
[requêtes et plans](../../preuves/L6_distribution/mongodb/mongodb_verification.txt),
[comparaison](../../preuves/L6_distribution/mongodb/comparaison_contenu.txt),
[panne et reprise](../../preuves/L6_distribution/mongodb/mongodb_panne_reprise.txt).
Le [bilan de sharding](mongodb_sharding.md) explique la clé et les limites CAP/PACELC.

## Arrêt et limites

```powershell
docker compose -f nosql/compose.yaml stop
```

Pour reprendre, relancer le démarrage puis les vérifications, sans réimporter.
Le laboratoire n'a aucun port publié ; accès par `docker exec` uniquement. Il
utilise un seul membre par replica set, sans haute disponibilité, TLS ni comptes
applicatifs de production. Il tourne sur l'ordinateur local. La projection est
reconstruisible depuis le CSV, sans synchronisation automatique avec Oracle.
La contrainte supplémentaire du groupe reste à obtenir avant de confirmer la
localisation des données. La fragmentation, les liens, les vues globales et la
panne Oracle restent à mettre en œuvre.
