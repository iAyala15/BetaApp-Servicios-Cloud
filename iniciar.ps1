$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (!(Test-Path .env)) {
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $values = foreach ($key in 'DB_PASSWORD','JWT_SECRET') {
            $bytes = New-Object byte[] 48
            $rng.GetBytes($bytes)
            "$key=$([Convert]::ToBase64String($bytes))"
        }
        [IO.File]::WriteAllLines((Join-Path $PSScriptRoot '.env'), [string[]]$values)
    } finally { $rng.Dispose() }
}
docker compose up -d --build --wait
if ($LASTEXITCODE) { exit $LASTEXITCODE }
Write-Host 'BetaApp disponible en http://localhost:4200'
