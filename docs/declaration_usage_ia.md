# Déclaration d’usage de l’IA

**Data Storage Systems — groupe 08**

Nous avons utilisé ChatGPT/Codex pour générer et mettre en forme le rapport final à partir des consignes, des scripts du dépôt et des sorties de nos essais. L’outil a regroupé les résultats par livrable et proposé la rédaction des deux fiches de décision. Les chiffres du rapport sont issus des fichiers du groupe, des exécutions consignées dans les preuves ou de calculs vérifiables à partir de ces sorties.

Codex a également aidé à préparer et corriger certains scripts SQL et Python, les scripts de test MongoDB et Redis, ainsi que les guides et la procédure de rejeu. Nous avons conservé les scripts corrigés et les passages qui correspondent aux essais réalisés. Les tableaux du rapport signalent les éléments qui restent à vérifier.

Une première version du chargement générée avec cette aide utilisait l’indice de `FORALL` dans une expression de calcul de numéro de ligne. Dans SQL Developer, le script affichait le début du lot puis s’arrêtait sans message de succès. Le comptage des tables brutes donnait zéro ligne. La lecture du SQL généré a permis de repérer l’expression. Les numéros sont désormais préparés dans une collection et lus par `v_numeros(i)`. Le chargement corrigé a validé 365 069 réservations.

Les traces d’exécution et captures jointes correspondent à des essais réels. Les résultats d’un test sur le kit local et ceux d’un test antérieur sur SQL Developer sont identifiés par leur lot et leur environnement lorsqu’ils diffèrent.
