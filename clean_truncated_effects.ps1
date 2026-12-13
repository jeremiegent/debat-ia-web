$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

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

function Write-TimestampsFile([string]$outPath) {
  $lines = @(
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
      $formatted = Format-BerlinDateTime $lw
      $lines += ('  "{0}": "{1}",' -f $key, $formatted)
    } else {
      $lines += ('  "{0}": "",' -f $key)
    }
  }
  $lines += "};"
  [System.IO.File]::WriteAllText($outPath, ($lines -join "`n") + "`n", $utf8NoBom)
}

$homePath = $pages["home"]
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

Copy-Item -Path $homePath -Destination ($homePath + ".bak") -Force

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# Supprimer tout bloc useEffect tronque finissant par 'if (typeof window !== "undefined") {\r?\n  \});' hors du module balise
$truncatedEffectPattern = '(?ms)^[ \t]*useEffect\(\(\) => \{[\s\S]*?if \(typeof window !== "undefined"\) \{\s*\n[ \t]*\}\);\s*\n?'
$raw = [regex]::Replace($raw, $truncatedEffectPattern, "")

# Supprimer aussi d'eventuels blocs 'useEffect(() => { const allArrays: unknown[][] = [];' orphelins avant SCORING_MODULE_START
$startTag = "// === SCORING_MODULE_START ==="
$modIdx = $raw.IndexOf($startTag)
if ($modIdx -gt 0) {
  $prefix = $raw.Substring(0, $modIdx)
  $suffix = $raw.Substring($modIdx)
  $prefix = [regex]::Replace(
    $prefix,
    '(?ms)^[ \t]*useEffect\(\(\) => \{\s*\n[ \t]*const allArrays: unknown\[\]\[\] = \[\];[\s\S]*?\n[ \t]*\}\);\s*\n?',
    ""
  )
  $raw = $prefix + $suffix
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Blocs useEffect tronques supprimes dans src/app/page.tsx." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green