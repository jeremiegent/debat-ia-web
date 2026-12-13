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

# 1. Supprimer la ligne "Mise a jour : ..." sur hall-of-fame/page.tsx
$hofPath = $pages["hall-of-fame"]
if (Test-Path $hofPath) {
  $hofLines = ([System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $hofFiltered = New-Object System.Collections.Generic.List[string]
  foreach ($ln in $hofLines) {
    if ($ln -match '(?i)(mise\s+[àa]\s+jour\s*:|last\s+updated\s*:)') {
      continue
    }
    $hofFiltered.Add($ln)
  }
  [System.IO.File]::WriteAllText($hofPath, (($hofFiltered.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Ligne 'Mise a jour' retiree de hall-of-fame." -ForegroundColor Green
}

# 2. Renforcer le contraste du texte et des cartes sur hall-of-fame, documentation et guide-cles
foreach ($k in @("hall-of-fame", "documentation", "guide-cles")) {
  $fp = $pages[$k]
  if (-not (Test-Path $fp)) { continue }

  $raw = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

  # Fonds clairs/sombres peu opaques -> carte sombre lisible
  $updated = [regex]::Replace($raw, '\bbg-(?:white|black)/(?:5|10|15|20|25|30|40|50)\b', 'bg-slate-900/90')
  $updated = [regex]::Replace($updated, '\bbg-(?:slate|gray|zinc|neutral)-(?:700|800|900|950)/(?:10|15|20|25|30|40|50|60|70)\b', 'bg-slate-900/90')

  # Textes sombres ou a faible opacite -> texte clair net
  $updated = [regex]::Replace($updated, '\btext-(?:slate|gray|zinc|neutral)-(?:500|600|700|800|900|950)(?:/\d+)?\b', 'text-slate-100')
  $updated = [regex]::Replace($updated, '\btext-(?:slate|gray|zinc|neutral|white)-(?:100|200|300|400)/(?:10|15|20|25|30|40|50|60|70|75)\b', 'text-slate-100')

  # Opacite globale des elements
  $updated = [regex]::Replace($updated, '\bopacity-(?:[1-9]0|95)\b', 'opacity-100')

  [System.IO.File]::WriteAllText($fp, $updated, $utf8NoBom)
  Write-Host "OK - Contraste mis a jour sur $k." -ForegroundColor Green
}

# 3. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green