$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Corriger la combo de langue dans Hall of Fame
if (Test-Path $hofPath) {
  $hofRaw = [System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)
  $frText = "Fran" + [char]0x00E7 + "ais"
  $esText = "Espa" + [char]0x00F1 + "ol"
  $hofFixed = [regex]::Replace($hofRaw, '(<option\s+value="fr"\s*>)[^<]*(</option>)', "`$1$frText`$2")
  $hofFixed = [regex]::Replace($hofFixed, '(<option\s+value="es"\s*>)[^<]*(</option>)', "`$1$esText`$2")
  [System.IO.File]::WriteAllText($hofPath, $hofFixed, $utf8NoBom)
  Write-Host "OK - Hall of Fame ecrit en UTF-8 sans BOM : $hofPath" -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $hofPath"
}

# 2. Remplacer tout await res.json() par une lecture securisee res.text() + JSON.parse
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $safeJsonSnippet = '(await (async () => { const __t = await res.text(); if (!__t || !__t.trim()) throw new Error("Reponse vide (HTTP " + res.status + ")"); return JSON.parse(__t); })())'
  $pageFixed = [regex]::Replace($pageRaw, 'await\s+res\.json\(\)', $safeJsonSnippet)
  [System.IO.File]::WriteAllText($pagePath, $pageFixed, $utf8NoBom)
  Write-Host "OK - Lecture JSON securisee dans : $pagePath" -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $pagePath"
}