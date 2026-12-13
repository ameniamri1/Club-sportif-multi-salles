# Club sportif multi-salles

Projet Data Storage Systems, groupe 08. La plateforme gère les adhérents, les cours et les réservations de trois salles.

## Rejouer le projet

Sous Windows, extraire tout le kit ou cloner le dépôt. Démarrer Docker Desktop en mode conteneurs Linux et vérifier que Python 3 est disponible dans le PATH. Double-cliquer sur **[Rejouer_Projet.cmd](Rejouer_Projet.cmd)** pour lancer Oracle, MongoDB et Redis dans l'ordre. Les deux journaux d'exécution sont enregistrés à la racine.

Pour rejouer une seule partie, utiliser l'un des lanceurs suivants.

| Action | Résultat |
| --- | --- |
| Double-cliquer sur [Rejouer_Oracle.cmd](Rejouer_Oracle.cmd) | Crée une base Oracle Free locale dans un conteneur dédié, charge les CSV, puis exécute les contrôles C1 à C9 et les scripts Oracle de L1 à L6. Le journal `g08-rejeu-*.log` est enregistré à la racine. |
| Double-cliquer sur [Rejouer_NoSQL.cmd](Rejouer_NoSQL.cmd) avec Python 3 disponible dans le PATH | Démarre MongoDB et Redis, charge ou vérifie le catalogue, teste la panne et la reprise d'un shard, puis vérifie l'expiration et la déconnexion Redis. Le journal `g08-nosql-*.log` est enregistré à la racine. |

Le premier lancement peut prendre plusieurs minutes pour télécharger les images, initialiser Oracle et importer les réservations. Les scripts utilisent l'identifiant du lot créé pendant le chargement. Le lanceur Oracle effectue une série L3 de cinq passages par défaut. Pour reproduire la campagne du rapport, lancer `.\Rejouer_Oracle.cmd -Series 30` depuis PowerShell.

### Rejouer sur le kit du cours

Le [guide de rejeu sur kit neuf](docs/rejeu_kit_neuf.md) donne la connexion, l'ordre des fichiers et le résultat à vérifier pour chaque étape. Dans SQL Developer, ouvrir les fichiers directement et les lancer avec **F5**. Les scripts d'import générés sont fournis avec les quatre CSV. Après le chargement, utiliser l'ID affiché sur la ligne `SUCCES` pour les contrôles et les requêtes.

## Rapport et résultats

- [Rapport final en PDF](Rapport_G08.pdf) et [version Word](Rapport_G08.docx). Les ADR et les schémas figurent dans les annexes.
- [Valeurs de contrôle C1 à C9](docs/L2_chargement_sql/resultats_controles.md) et [résultats des dix requêtes métier](preuves/requetes_metier/resultats_oracle_lot_6.txt).
- [Mesures de dénormalisation](docs/L3_normalisation/denormalisation.md), [preuves du rejeu](preuves/rejeu_kit_neuf/) et [journal de bord](docs/journal_de_bord.md).
- [Déclaration d'usage de l'IA](docs/declaration_usage_ia.md).

Les fichiers sources sont dans [data/raw](data/raw/), les scripts Oracle dans [sql](sql/), et les outils de génération dans [run](run/). Pour reconstruire le CSV à plat de L3, lancer `python run/generer_operations_a_plat.py`.
