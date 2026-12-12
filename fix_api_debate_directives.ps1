$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $routePath)) {
  Write-Error "Fichier introuvable : $routePath"
}

$raw = [System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)

# 1. Retirer export const runtime = "nodejs"; (incompatible avec cacheComponents)
$clean = [regex]::Replace($raw, '(?m)^\s*export\s+const\s+runtime\s*=\s*["'']nodejs["'']\s*;\s*\r?\n?', '')

# 2. Retirer "use client"; d'une route API serveur
$clean = [regex]::Replace($clean, '(?m)^\s*"use client"\s*;\s*\r?\n?', '')

[System.IO.File]::WriteAllText($routePath, $clean.TrimStart(), $utf8NoBom)
Write-Host "OK - Directives nettoyees dans src/app/api/debate/route.ts (UTF-8 sans BOM)." -ForegroundColor Green