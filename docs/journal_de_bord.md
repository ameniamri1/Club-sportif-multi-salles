# Journal de bord

## 2026-11-01

- Mise en place du dossier de travail pour L1, L2 et L3, puis copie des quatre CSV dans `data/raw/`.
- Initialisation du dépôt Git et publication de la structure sur GitHub.
- Exploration des fichiers avec Pandas et ajout du script dans `run/` pour pouvoir relancer les calculs.
- Correction du calcul de C6 : il faut inclure les annulations valides et regrouper les adhérents par email normalisé. Le résultat est de 12 258 personnes sur plusieurs sites.
- Création des tables et contraintes L1 sur Oracle. Les captures sont rangées dans `preuves/`.
- Préparation du chargement L2 : génération locale des fichiers SQL, insertions par blocs et validation des quatre fichiers dans une même transaction.
- Les premiers essais dans SQL Developer affichaient `DEBUT : ID_LOT=...`, puis se terminaient sans message de succès. Les comptages renvoyaient zéro ligne et le lot recherché n'était pas visible dans la connexion utilisée.
- Une erreur a été trouvée dans le SQL généré : le numéro de ligne utilisait directement l'indice `i` du FORALL dans une expression. Cet indice doit uniquement servir à accéder à une collection. La génération utilise désormais `v_numeros(i)`.
- Régénération des scripts avec des messages de progression. Le chargement corrigé s'est terminé avec succès sur le lot 6 : 4 salles, 20 467 adhérents, 28 571 cours et 365 069 réservations.
- Vérification des quatre effectifs dans Oracle, puis création des vues de validation. La sortie contient 553 réservations à examiner, 33 emails manquants et 102 lignes avec un email normalisé partagé. Les recherches complémentaires d'anomalies techniques n'ont renvoyé aucune ligne.
- Nettoyage des anciennes générations et du cache Python. La version utilisée pour l'import est conservée dans `sql/02_import/generated/`. Le lanceur PowerShell non implémenté a été retiré.
- Exécution des contrôles C1 à C9 sur le lot 6. Les résultats correspondent à l'exploration des CSV, notamment 20 416 personnes, 553 opérations invalides et 12 258 personnes ayant réservé sur plusieurs sites. Le tableau complet et la sortie Oracle sont conservés avec les documents L2 et les preuves.
- Début de L3 pendant l'exécution des requêtes métier : préparation du fichier à plat, des dépendances fonctionnelles et de la justification de la 3NF.
- Proposition d'une copie de reporting avec le site et la catégorie dans les opérations. La comparaison prévue utilise des tables typées des deux côtés pour distinguer le coût de la jointure de celui des conversions des données brutes. Les scripts de préparation et de mesure restent à exécuter sur Oracle après L2.
- Après une attente de trente minutes sur Q03, remplacement de NOT EXISTS par MINUS. Q04 est réécrite avec une division par comptage et une sous-requête corrélée sur les sites du lot.
- Exécution réussie des dix requêtes métier sur le lot 6. Q03 renvoie zéro ligne en 2,976 secondes et Q04 affiche vingt lignes en 4,195 secondes. Les résultats et les temps de ce passage sont consignés dans les documents L2 ; la sortie Oracle est conservée dans `preuves/requetes_metier/`.
- La première copie L3 a échoué avec ORA-08177 en mode SERIALIZABLE après création des tables. Remplacement par READ COMMITTED avec verrouillage temporaire des sources et ajout d'un script de reprise sur tables vides. La reprise sur le lot 6 a réussi : 364 516 opérations dans chaque version, sans écart de contenu.
- Première comparaison de Q06 sur Oracle : résultats identiques, médianes de 0,08 s et 0,06 s après chauffe et cinq passages. La baisse de 25 % reste à confirmer sur plusieurs séries. Les plans sont indisponibles faute de droits sur V_$SQL ; aucune lecture de blocs n'est renseignée. Stockage alloué : 47 Mio pour la référence normalisée et 48 Mio pour la copie avec leurs index. Les sorties sont conservées dans `preuves/L3_normalisation/mesures_oracle_lot_6.txt`.
- Deuxième série de Q06 sur le lot 6 : résultats toujours identiques, médianes de 0,07 s et 0,04 s, soit une baisse d'environ 42,9 %. La copie est plus rapide dans chacun des dix passages des deux séries, sans garantie d'un pourcentage stable sur ces durées courtes. Le stockage reste inchangé et les plans restent inaccessibles avec les droits actuels. La deuxième sortie a été ajoutée aux preuves et l'analyse L3 actualisée.
- Adaptation du script de mesure pour lancer automatiquement 30 séries de cinq passages, soit 150 mesures par version hors chauffe. Ajout des médianes par série, des deux résumés globaux et du nombre de séries où la copie est plus rapide. Les mesures de ces 30 séries restent à exécuter dans SQL Developer.
- Exécution de la campagne de 30 séries sur Oracle pour le lot 6. Les 150 mesures par version donnent des médianes de 0,07 s et 0,05 s, soit une baisse de 28,57 %. La médiane dénormalisée est inférieure dans 29 séries et égale dans une série ; les résultats de Q06 sont identiques. Relecture des 150 couples de mesures et vérification du bilan. Stockage inchangé, plans toujours inaccessibles. La sortie complète est conservée dans `preuves/L3_normalisation/mesures_oracle_lot_6_30_series.txt` et l'étude L3 a été actualisée.

## 2026-12-05 — Contribution d’Ikram, L4 et L5

- Reprise des travaux sur la base Oracle locale, service FREEPDB1, schéma PROJET_MULTISITE et lot 26. Chargement métier vérifié : 4 sites, 20 416 usagers, 20 467 correspondances sources, 28 571 ressources et 364 516 opérations valides.
- Vérification de la compilation des trois déclencheurs et du package PKG_RESERVATION : objets VALID, aucune erreur de compilation affichée.
- Validation des six tests fonctionnels : groupe multisite, refus de sur-réservation, atomicité après erreur d’insertion, contrôles des dates et audit transactionnel. Données de test annulées.
- Démonstration avec deux sessions : sans verrouillage, deux réservations occupent chacune des ressources de capacité 1. Avec le package, B attend la libération des verrous de A pendant 58,05 secondes, puis refuse le groupe avec ORA-20107 après le COMMIT de A. Aucun groupe ni opération de B conservé.
- Nettoyage des données de concurrence : retour à 28 571 ressources et 364 516 opérations.
- Mesure de Q03, Q04 et Q09 sur trois passages avant et après optimisation. Les index ne démontrent aucun gain pour Q03 et Q04 sur ce lot.
- Création de MV_DEPENSES_CONFIRMEES : 20 416 personnes, 336 092 réservations confirmées et montant total de 2 016 406. Comparaison initiale avec les agrégats sources : aucun écart.
- Première campagne : médiane de Q09 réduite de 1,898 s à 0,021 s ; lectures logiques réduites de 12 757 à 288. Coût de création de la vue matérialisée : 2,584 s.
- Création du compte L5_LECTURE et du rôle ROLE_LECTURE_STATS. Lecture autorisée des statistiques et des emails masqués ; accès direct aux quatre objets sensibles testés refusé avec ORA-00942.
- Activation de la politique L5_AUDIT_LECTURE et consultation des traces d’audit unifié avec SYS.
- Détection d’une dépendance des conversions numériques aux paramètres de session : les statistiques étaient vides avec le format français. Correction des conversions dans validate_data.sql ; totaux corrects sous format français et contrôles C1 à C9 inchangés.
- Recompilation de la vue matérialisée après correction : vue et table de stockage VALID, totaux conservés.
- Nouvelle série optimisée après correction : médianes Q03 = 2,247 s, Q04 = 3,160 s et Q09 = 0,014 s. Cette série est distinguée de la campagne précédente.
- Rédaction des trois documents L4 et des trois documents L5. Les captures effectivement disponibles sont conservées dans preuves/.
