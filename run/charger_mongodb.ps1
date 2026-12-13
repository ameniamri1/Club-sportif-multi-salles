param([string]$Conteneur = 'g08-mongos')
$ErrorActionPreference = 'Stop'
$racineProjet = Split-Path $PSScriptRoot -Parent
$donnees = Join-Path $racineProjet 'data/derived/mongodb/cours.ndjson'
if (-not (Test-Path -LiteralPath $donnees)) { throw 'Lancer generer_catalogue_mongodb.py avant le chargement.' }
function Invoke-Docker {
    param([string[]]$Commande)
    & docker @Commande
    if ($LASTEXITCODE -ne 0) { throw "Commande Docker echouee : $($Commande[0])" }
}
Invoke-Docker -Commande @('cp', (Join-Path $racineProjet 'nosql/mongodb/01_preparer.js'), "${Conteneur}:/tmp/g08-preparer.js")
Invoke-Docker -Commande @('cp', (Join-Path $racineProjet 'nosql/mongodb/02_verifier.js'), "${Conteneur}:/tmp/g08-verifier.js")
Invoke-Docker -Commande @('exec', $Conteneur, 'mongosh', '--quiet', '--file', '/tmp/g08-preparer.js')
Invoke-Docker -Commande @('cp', $donnees, "${Conteneur}:/tmp/g08-cours.ndjson")
# Insertions uniquement : pas de --drop, --upsert ou contournement du validateur.
Invoke-Docker -Commande @('exec', $Conteneur, 'mongoimport', '--host', 'localhost:27017', '--db', 'groupe08_l6_l7', '--collection', 'cours', '--file', '/tmp/g08-cours.ndjson', '--stopOnError')
Invoke-Docker -Commande @('exec', $Conteneur, 'mongosh', '--quiet', '--file', '/tmp/g08-verifier.js')
Invoke-Docker -Commande @('exec', $Conteneur, 'mongoexport', '--host', 'localhost:27017', '--db', 'groupe08_l6_l7', '--collection', 'cours', '--out', '/tmp/g08-export.ndjson')
Invoke-Docker -Commande @('cp', "${Conteneur}:/tmp/g08-export.ndjson", (Join-Path $racineProjet 'data/derived/mongodb/export_controle.ndjson'))
& python (Join-Path $PSScriptRoot 'verifier_catalogue_mongodb.py')
if ($LASTEXITCODE -ne 0) { throw 'Ecart de contenu du catalogue' }
