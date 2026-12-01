$ErrorActionPreference = 'Stop'
$racineProjet = Split-Path $PSScriptRoot -Parent
$composeProjet = Join-Path $racineProjet 'nosql/compose.yaml'
& docker compose -f $composeProjet up -d
if ($LASTEXITCODE -ne 0) { throw 'Echec du demarrage Docker' }

function Invoke-Mongo {
    param([string]$Conteneur, [string]$Code)
    # Le code passe par stdin : PowerShell 5 ne doit pas retirer ses guillemets.
    $Code = 'function commande(r) { if(r.ok !== 1) throw new Error(EJSON.stringify(r)); return r; }' + $Code
    $sortie = $Code | & docker exec -i $Conteneur mongosh --quiet --file /dev/stdin 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($sortie -join "`n") }
    $sortie | Write-Output
}

foreach ($nom in @('g08-mongo-config', 'g08-mongo-shard1', 'g08-mongo-shard2')) {
    $pret = $false
    for ($essai = 0; $essai -lt 30; $essai++) {
        & docker exec $nom mongosh --quiet --eval 'quit(db.adminCommand({ping:1}).ok === 1 ? 0 : 1)' 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) { $pret = $true; break }
        Start-Sleep -Seconds 1
    }
    if (-not $pret) { throw "MongoDB indisponible : $nom" }
}

# Relançable sur les seuls replica sets dédiés ; aucune reconfiguration forcée.
Invoke-Mongo 'g08-mongo-config' 'try { rs.status(); } catch(e) { if(e.code !== 94) throw e; rs.initiate({_id:"g08-config",configsvr:true,members:[{_id:0,host:"config:27017"}]}); }'
Invoke-Mongo 'g08-mongo-shard1' 'try { rs.status(); } catch(e) { if(e.code !== 94) throw e; rs.initiate({_id:"g08-shard1",members:[{_id:0,host:"shard1:27017"}]}); }'
Invoke-Mongo 'g08-mongo-shard2' 'try { rs.status(); } catch(e) { if(e.code !== 94) throw e; rs.initiate({_id:"g08-shard2",members:[{_id:0,host:"shard2:27017"}]}); }'
foreach ($nom in @('g08-mongo-config', 'g08-mongo-shard1', 'g08-mongo-shard2')) {
    Invoke-Mongo $nom 'let pret=false; for(let i=0;i<40;i++){if(db.hello().isWritablePrimary){pret=true;break;} sleep(500);} if(!pret) throw new Error("Primaire indisponible");'
}
Invoke-Mongo 'g08-mongos' 'let pret=false; for(let i=0;i<40;i++){try{if(db.adminCommand({ping:1}).ok===1){pret=true;break;}}catch(e){} sleep(500);} if(!pret) throw new Error("Routeur indisponible"); commande(sh.addShard("g08-shard1/shard1:27017")); commande(sh.addShard("g08-shard2/shard2:27017")); printjson(db.adminCommand({listShards:1}));'
