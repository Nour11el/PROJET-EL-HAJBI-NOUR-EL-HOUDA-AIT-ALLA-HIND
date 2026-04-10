# Configure DATABASE_URL dans backend\.env avec votre mot de passe PostgreSQL réel.
# Exécution : clic droit → Exécuter avec PowerShell, ou : powershell -ExecutionPolicy Bypass -File .\scripts\configurer_postgres.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$envFile = Join-Path $root "backend\.env"

Write-Host "Mot de passe de l'utilisateur PostgreSQL ""postgres"" (celui défini à l'installation) :"
$secure = Read-Host -AsSecureString
$BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
$plain = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)

$passEnc = [uri]::EscapeDataString($plain)
$url = "postgresql://postgres:${passEnc}@localhost:5432/presence_etudiant"

$content = @()
if (Test-Path $envFile) {
    Get-Content $envFile -Encoding UTF8 | ForEach-Object {
        if ($_ -match '^\s*DATABASE_URL=') {
            $content += "DATABASE_URL=$url"
        } else {
            $content += $_
        }
    }
} else {
    $content = @(
        "DATABASE_URL=$url",
        "SECRET_KEY=dev-secret-key-change-in-production-min-32-chars!!",
        "ALGORITHM=HS256",
        "ACCESS_TOKEN_EXPIRE_MINUTES=1440",
        "CORS_ORIGINS=http://127.0.0.1:8000,http://localhost:8000,http://127.0.0.1,http://localhost"
    )
}

# Si pas de ligne DATABASE_URL trouvée
$hasDb = ($content | Where-Object { $_ -match '^\s*DATABASE_URL=' }).Count -gt 0
if (-not $hasDb) {
    $content = @("DATABASE_URL=$url") + $content
}

$content | Set-Content $envFile -Encoding UTF8
Write-Host "Fichier mis à jour : $envFile"
Write-Host "Ensuite : appliquez database\init.sql et database\seed.sql (pgAdmin ou psql), puis relancez uvicorn."
