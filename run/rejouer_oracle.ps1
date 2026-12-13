param([ValidateRange(1, 100)][int]$Series = 1)

$ErrorActionPreference = 'Stop'
$racine = Split-Path $PSScriptRoot -Parent
$conteneur = 'g08-rejeu-' + [guid]::NewGuid().ToString('N').Substring(0, 12)
$journal = Join-Path $racine "$conteneur.log"
$image = 'gvenzl/oracle-free:23-slim'
$ancienSecret = $env:ORACLE_PASSWORD
$env:ORACLE_PASSWORD = 'G08a' + [guid]::NewGuid().ToString('N')
$cree = $false

function Invoke-Docker {
    & docker @args
    if ($LASTEXITCODE -ne 0) { throw "Echec Docker ($($args[0]), code $LASTEXITCODE)." }
}

try {
    Invoke-Docker info --format '{{.ServerVersion}}' | Out-Null
    Write-Host "Demarrage Oracle dans $conteneur. Le premier lancement telecharge l'image."
    Invoke-Docker run --detach --name $conteneur --env ORACLE_PASSWORD $image | Out-Null
    $cree = $true

    $limite = (Get-Date).AddMinutes(15)
    do {
        & docker exec $conteneur healthcheck.sh 2>$null | Out-Null
        $pret = $LASTEXITCODE -eq 0
        if (-not $pret) { Start-Sleep -Seconds 5 }
    } until ($pret -or (Get-Date) -ge $limite)
    if (-not $pret) { throw "Oracle indisponible. Consulter docker logs $conteneur." }

    Invoke-Docker cp (Join-Path $racine 'sql') "${conteneur}:/tmp/g08sql"
    Invoke-Docker cp (Join-Path $PSScriptRoot 'rejouer_oracle.sh') "${conteneur}:/tmp/rejouer_oracle.sh"
    & docker exec $conteneur bash /tmp/rejouer_oracle.sh $Series |
        Tee-Object -FilePath $journal
    if ($LASTEXITCODE -ne 0) { throw "Le rejeu a echoue. Voir $journal." }
    Write-Host "Resultats : $journal"
} finally {
    $env:ORACLE_PASSWORD = $ancienSecret
    if ($cree) {
        Write-Host "Le conteneur conserve les resultats. Pour le retirer : docker rm -fv $conteneur"
    }
}
