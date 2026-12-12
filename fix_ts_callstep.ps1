$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $pagePath)) {
  Write-Error "Fichier introuvable : $pagePath"
}

$raw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

# 1. Retirer le helper readJsonSafe s'il a ete injecte
$raw = [regex]::Replace($raw, '(?ms)^\s*async function readJsonSafe\([\s\S]*?^\}\s*\r?\n?', '')

# 2. Remplacer tout appel a readJsonSafe(res) ou au snippet inline par un parseur JSON sur via res.text() sans casser le typage
$safeParseExpr = '(await (async () => { const __raw = await res.text(); if (!__raw || !__raw.trim()) throw new Error("Réponse vide du serveur (HTTP " + res.status + ")"); try { return JSON.parse(__raw); } catch { throw new Error("Réponse JSON invalide (HTTP " + res.status + ") : " + __raw.slice(0, 180)); } })())'

$raw = [regex]::Replace($raw, 'await\s+readJsonSafe\(\s*res\s*\)', $safeParseExpr)
$raw = [regex]::Replace($raw, 'await\s+res\.json\(\)', $safeParseExpr)

[System.IO.File]::WriteAllText($pagePath, $raw, $utf8NoBom)
Write-Host "src/app/page.tsx corrige et ecrit en UTF-8 sans BOM." -ForegroundColor Green