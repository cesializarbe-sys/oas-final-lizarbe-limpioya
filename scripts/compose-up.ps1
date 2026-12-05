#Requires -Version 7
# Genera claves de prueba (solo la primera vez) y levanta todo con Docker Compose
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$envFile = Join-Path $root '.env'
if (-not (Test-Path $envFile)) {
    'DB_MASTER', 'CATALOGO_DB', 'CLIENTES_DB', 'PEDIDOS_DB' |
        ForEach-Object { "${_}_PASSWORD=$([guid]::NewGuid().ToString('N'))" } |
        Set-Content $envFile
}
docker compose --project-directory $root up -d --build --wait
if ($LASTEXITCODE -ne 0) { throw 'docker compose fallo' }
docker compose --project-directory $root ps
Write-Host 'Abre http://localhost:8080' -ForegroundColor Green
