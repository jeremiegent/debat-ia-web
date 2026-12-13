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

foreach ($k in @("hall-of-fame", "documentation", "guide-cles")) {
  $fp = $pages[$k]
  if (-not (Test-Path $fp)) { continue }

  $raw = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

  # 1. Supprimer les modificateurs d'opacite sur le texte (ex: text-slate-400/70 -> text-slate-100)
  $updated = [regex]::Replace($raw, '\btext-(?:slate|gray|zinc|neutral|stone)-(?:100|200|300|400|500|600|700|800|900)(?:/\d+)?\b', 'text-slate-100')

  # 2. Rendre les fonds sombres nets sur les cartes et conteneurs (ex: bg-slate-900/20 -> bg-slate-900/90)
  $updated = [regex]::Replace($updated, '\bbg-(?:slate|gray|zinc|neutral|stone)-9(?:00|50)(?:/\d+)?\b', 'bg-slate-900/90')

  # 3. Harmoniser les bordures et opacites CSS
  $updated = [regex]::Replace($updated, '\bopacity-(?:[1-9]0|95)\b', 'opacity-100')
  $updated = [regex]::Replace($updated, '\bborder-(?:slate|gray|zinc|neutral|stone)-(?:700|800|900)(?:/\d+)?\b', 'border-slate-700/80')

  [System.IO.File]::WriteAllText($fp, $updated, $utf8NoBom)
  Write-Host "OK - Contraste renforce sur $k." -ForegroundColor Green
}

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green