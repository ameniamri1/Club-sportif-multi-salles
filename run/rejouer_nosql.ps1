$ErrorActionPreference = 'Stop'
$racine = Split-Path $PSScriptRoot -Parent
$catalogue = Join-Path $racine 'data/derived/mongodb'
$journal = Join-Path $racine ('g08-nosql-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')

function Invoke-Etape {
    param([string]$Script)
    Write-Host ">>> $Script"
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $Script) |
        Tee-Object -FilePath $journal -Append
    if ($LASTEXITCODE -ne 0) { throw "Echec de $Script. Voir $journal." }
}

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    throw 'Installer Python 3 et ajouter python au PATH.'
}
if (-not (Test-Path -LiteralPath (Join-Path $catalogue 'cours.ndjson'))) {
    & python (Join-Path $PSScriptRoot 'generer_catalogue_mongodb.py') |
        Tee-Object -FilePath $journal -Append
    if ($LASTEXITCODE -ne 0) { throw 'Echec de la generation du catalogue.' }
}

Invoke-Etape 'demarrer_nosql.ps1'
$nombre = "print(db.getSiblingDB('groupe08_l6_l7').cours.countDocuments({}))" |
    & docker exec -i g08-mongos mongosh --quiet --file /dev/stdin
if ($LASTEXITCODE -ne 0) { throw 'Impossible de lire le catalogue MongoDB.' }
if ($nombre -eq '0') {
    Invoke-Etape 'charger_mongodb.ps1'
} elseif ($nombre -ne '28571') {
    throw "Le catalogue contient $nombre documents. Utiliser un laboratoire neuf ou verifier le chargement partiel."
}
Invoke-Etape 'verifier_panne_mongodb.ps1'
Invoke-Etape 'verifier_sessions_redis.ps1'
Write-Host "SUCCES du rejeu NoSQL. Resultats : $journal"
