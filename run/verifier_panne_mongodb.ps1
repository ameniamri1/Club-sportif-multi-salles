$ErrorActionPreference = 'Stop'
$racineProjet = Split-Path $PSScriptRoot -Parent
function Invoke-Docker {
    param([string[]]$Commande)
    & docker @Commande
    if ($LASTEXITCODE -ne 0) { throw "Echec Docker : $($Commande[0])" }
}
Write-Output "Test panne MongoDB UTC : $([DateTime]::UtcNow.ToString('o'))"
# Refuser de laisser une expérience précédente incomplète passer pour l'état initial.
$etatInitial = & docker inspect g08-mongo-shard1 --format '{{.State.Running}}'
if ($LASTEXITCODE -ne 0 -or $etatInitial -ne 'true') { throw 'Le shard doit etre actif au depart.' }
Invoke-Docker -Commande @('cp', (Join-Path $racineProjet 'nosql/mongodb/03_panne.js'), 'g08-mongos:/tmp/g08-panne.js')
Invoke-Docker -Commande @('cp', (Join-Path $racineProjet 'nosql/mongodb/02_verifier.js'), 'g08-mongos:/tmp/g08-verifier.js')
Invoke-Docker -Commande @('exec', 'g08-mongos', 'mongosh', '--quiet', '--file', '/tmp/g08-verifier.js')
try {
    Invoke-Docker -Commande @('stop', 'g08-mongo-shard1')
    Invoke-Docker -Commande @('exec', 'g08-mongos', 'mongosh', '--quiet', '--file', '/tmp/g08-panne.js')
    Write-Output 'Lecture directe du shard2 reste disponible :'
    'print(db.getSiblingDB("groupe08_l6_l7").cours.countDocuments({}));' | & docker exec -i g08-mongo-shard2 mongosh --quiet --file /dev/stdin
    if ($LASTEXITCODE -ne 0) { throw 'Lecture du shard2 echouee' }
} finally {
    Invoke-Docker -Commande @('start', 'g08-mongo-shard1')
}
Write-Output 'Reprise : attendre le primaire puis comparer de nouveau le contenu.'
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'demarrer_nosql.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Reprise du cluster echouee' }
Invoke-Docker -Commande @('exec', 'g08-mongos', 'mongosh', '--quiet', '--file', '/tmp/g08-verifier.js')
Invoke-Docker -Commande @('exec', 'g08-mongos', 'mongoexport', '--host', 'localhost:27017', '--db', 'groupe08_l6_l7', '--collection', 'cours', '--out', '/tmp/g08-export.ndjson')
Invoke-Docker -Commande @('cp', 'g08-mongos:/tmp/g08-export.ndjson', (Join-Path $racineProjet 'data/derived/mongodb/export_controle.ndjson'))
& python (Join-Path $PSScriptRoot 'verifier_catalogue_mongodb.py')
if ($LASTEXITCODE -ne 0) { throw 'Ecart apres reprise' }
