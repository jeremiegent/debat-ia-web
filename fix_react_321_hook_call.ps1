$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

# 1. Verifier les copies multiples de React dans node_modules
$reactDirs = Get-ChildItem (Join-Path $projectRoot "node_modules") -Filter "react" -Directory -ErrorAction SilentlyContinue
$nestedReact = Get-ChildItem (Join-Path $projectRoot "node_modules") -Path "*\node_modules\react" -Directory -ErrorAction SilentlyContinue
if ($nestedReact.Count -gt 0) {
  Write-Host "Attention : instances imbriquees de 'react' detectees :" -ForegroundColor Yellow
  $nestedReact | ForEach-Object { Write-Host ("  - {0}" -f $_.FullName) -ForegroundColor Yellow }
} else {
  Write-Host "OK - Aucune instance imbriquee de 'react' detectee." -ForegroundColor Green
}

# 2. Verifier et garantir que SCORING_MODULE est bien a l'interieur du composant principal
$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
$startTag = "// === SCORING_MODULE_START ==="
$endTag = "// === SCORING_MODULE_END ==="
$sIdx = $raw.IndexOf($startTag)
$eIdx = if ($sIdx -ge 0) { $raw.IndexOf($endTag, $sIdx) } else { -1 }

if ($sIdx -ge 0 -and $eIdx -gt $sIdx) {
  $lineStart = $raw.LastIndexOf("`n", $sIdx)
  $bStart = if ($lineStart -ge 0) { $lineStart + 1 } else { 0 }
  $lineEnd = $raw.IndexOf("`n", $eIdx)
  $bEnd = if ($lineEnd -ge 0) { $lineEnd + 1 } else { $raw.Length }

  $modBlock = $raw.Substring($bStart, $bEnd - $bStart).TrimEnd()
  $withoutMod = $raw.Remove($bStart, $bEnd - $bStart)

  # Trouver la fonction composant principale et son dernier "  return ("
  $compMatch = [regex]::Match($withoutMod, '(?m)^export\s+(?:default\s+)?function\s+[A-Za-z0-9_]+\s*\([^)]*\)\s*\{')
  $lastReturnIdx = $withoutMod.LastIndexOf("`n  return (")

  if ($compMatch.Success -and $lastReturnIdx -gt $compMatch.Index) {
    $raw = $withoutMod.Insert($lastReturnIdx, "`n" + $modBlock + "`n")
    [System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
    Write-Host "OK - Module de scoring confirme a l'interieur du composant principal." -ForegroundColor Green
  }
}

# 3. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
$pages = @{
  "home"          = Join-Path $projectRoot "src\app\page.tsx"
  "hall-of-fame"  = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
  "profil"        = Join-Path $projectRoot "src\app\profil\page.tsx"
  "documentation" = Join-Path $projectRoot "src\app\documentation\page.tsx"
  "guide-cles"    = Join-Path $projectRoot "src\app\guide-cles\page.tsx"
  "reset-pw"      = Join-Path $projectRoot "src\app\reinitialiser-mot-de-passe\page.tsx"
}

$berlinTz = [System.TimeZoneInfo]::FindSystemTimeZoneById("W. Europe Standard Time")
function Format-BerlinDateTime([datetime]$dt) {
  $utcDt = $dt.ToUniversalTime()
  $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
  $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
  return ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
}

$tsLines = @(
  "// Auto-generated page last-modified timestamps in German time (Europe/Berlin).",
  "export type PageTimestampKey =",
  '  | "home"',
  '  | "hall-of-fame"',
  '  | "profil"',
  '  | "documentation"',
  '  | "guide-cles"',
  '  | "reset-pw";',
  "",
  "export const PAGE_LAST_UPDATED_DE: Record<PageTimestampKey, string> = {"
)
foreach ($key in $pages.Keys) {
  $p = $pages[$key]
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $tsLines += ('  "{0}": "{1}",' -f $key, (Format-BerlinDateTime $lw))
  } else {
    $tsLines += ('  "{0}": "",' -f $key)
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green