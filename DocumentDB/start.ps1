# Demarre MongoDB dans Docker avec un port hote garanti libre.
# Usage : .\start.ps1            -> utilise MONGO_PORT de .env, sinon prend le suivant libre
#         .\start.ps1 -Strict    -> echoue si le port demande est deja pris
# (fichier volontairement ASCII : PowerShell 5.1 lit mal l'UTF-8 sans BOM)
param([switch]$Strict)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

function Read-EnvFile($path) {
    $h = @{}
    Get-Content $path | Where-Object { $_ -match '^\s*[^#\s][^=]*=' } | ForEach-Object {
        $k, $v = $_ -split '=', 2
        $h[$k.Trim()] = $v.Trim()
    }
    $h
}

function Test-PortFree([int]$port) {
    # 1) Un bind reel detecte aussi les plages reservees par Windows / Hyper-V
    try {
        $l = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $port)
        $l.Start(); $l.Stop()
    } catch { return $false }
    # 2) Port deja publie par un conteneur Docker (meme arrete)
    $published = docker ps -a --format '{{.Ports}}' | Out-String
    if ($published -match "[:\s]$port->") { return $false }
    return $true
}

if (-not (Test-Path .env)) { throw "Fichier .env introuvable. Copiez .env.example vers .env et renseignez les valeurs." }
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw "Docker introuvable. Lancez Docker Desktop." }
docker info 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Le demon Docker ne repond pas. Lancez Docker Desktop." }

$cfg = Read-EnvFile ".env"
$port = [int]$cfg['MONGO_PORT']
$name = $cfg['CONTAINER_NAME']
$pass = $cfg['MONGO_ROOT_PASSWORD']
if ([string]::IsNullOrEmpty($pass) -or $pass -like 'CHANGE_ME*') {
    throw "Definissez MONGO_ROOT_PASSWORD dans .env (valeur CHANGE_ME interdite)."
}

# Si NOTRE conteneur existe deja sur ce port, ce n'est pas un conflit
$cur = $null
$mine = docker ps -a --format '{{.Names}}' | Where-Object { $_ -eq $name }
if ($mine) {
    $pb = docker inspect -f '{{json .HostConfig.PortBindings}}' $name | ConvertFrom-Json
    $cur = [int]$pb.'27017/tcp'[0].HostPort
}
if ($cur -ne $port -and -not (Test-PortFree $port)) {
    if ($Strict) { throw "Le port $port est deja attribue." }
    $orig = $port
    do { $port++ } until ((Test-PortFree $port) -or $port -gt 65535)
    if ($port -gt 65535) { throw "Aucun port libre trouve." }
    Write-Warning "Port $orig occupe -> utilisation du port $port"
    (Get-Content .env) -replace '^MONGO_PORT=.*', "MONGO_PORT=$port" | Set-Content .env
}

docker compose up -d --wait
if ($LASTEXITCODE -ne 0) { docker compose logs --tail 50; throw "Echec du demarrage." }

$cfg = Read-EnvFile ".env"
Write-Host ""
Write-Host "MongoDB est healthy sur le port $($cfg['MONGO_PORT'])" -ForegroundColor Green
Write-Host ("URI : mongodb://{0}:<mot_de_passe>@localhost:{1}/{2}?authSource=admin" -f $cfg['MONGO_ROOT_USER'], $cfg['MONGO_PORT'], $cfg['MONGO_DB'])
