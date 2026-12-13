param([string]$Conteneur = 'g08-redis')
$ErrorActionPreference = 'Stop'

function Invoke-Redis {
    param([string[]]$Commande)
    $sortie = & docker exec $Conteneur redis-cli --raw @Commande
    if ($LASTEXITCODE -ne 0) { throw "Echec de redis-cli" }
    return ($sortie -join "`n")
}

# Chaque exécution possède ses clés ; aucune session existante n'est modifiée.
$jetonTest = [guid]::NewGuid().ToString('N')
$cleExpiration = "g08:test:session:$jetonTest`:expiration"
$cleDeconnexion = "g08:test:session:$jetonTest`:deconnexion"
$valeur = 'id_usager=1;id_salle=2'
Write-Output "Test Redis UTC : $([DateTime]::UtcNow.ToString('o'))"
if ((Invoke-Redis -Commande @('PING')) -ne 'PONG') { throw 'Redis indisponible' }
try {
    if ((Invoke-Redis -Commande @('SET', $cleExpiration, $valeur, 'EX', '3', 'NX')) -ne 'OK') {
        throw 'Creation session avec expiration echouee'
    }
    $lecture = Invoke-Redis -Commande @('GET', $cleExpiration)
    if ($lecture -ne $valeur) { throw 'Contenu de session incorrect' }
    $ttl = [int](Invoke-Redis -Commande @('TTL', $cleExpiration))
    if ($ttl -lt 0 -or $ttl -gt 3) { throw 'Expiration absente ou incorrecte' }
    Write-Output "Session retrouvee ; TTL observe : $ttl secondes"
    Start-Sleep -Seconds 4
    $apres = [int](Invoke-Redis -Commande @('EXISTS', $cleExpiration))
    if ($apres -ne 0) { throw 'Session toujours presente apres expiration' }
    Write-Output 'Apres expiration : EXISTS = 0'
    if ((Invoke-Redis -Commande @('SET', $cleDeconnexion, $valeur, 'EX', '60', 'NX')) -ne 'OK') {
        throw 'Creation session de deconnexion echouee'
    }
    if ((Invoke-Redis -Commande @('DEL', $cleDeconnexion)) -ne '1') { throw 'Suppression echouee' }
    if ((Invoke-Redis -Commande @('EXISTS', $cleDeconnexion)) -ne '0') { throw 'Session non supprimee' }
    Write-Output 'Deconnexion : DEL = 1 puis EXISTS = 0'
    Write-Output 'SUCCES : lecture, expiration et deconnexion verifiees.'
} finally {
    # Suppression limitée aux deux clés créées par cette exécution.
    $null = Invoke-Redis -Commande @('DEL', $cleExpiration, $cleDeconnexion)
}
