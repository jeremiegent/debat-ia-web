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

foreach ($k in @("documentation", "guide-cles")) {
  $fp = $pages[$k]
  if (-not (Test-Path $fp)) { continue }

  $raw = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $lines = $raw -split "`n"
  $filtered = New-Object System.Collections.Generic.List[string]

  foreach ($ln in $lines) {
    $tr = $ln.Trim()
    # Supprimer les <header ...></header> locaux vides ou <p></p> vides
    if ($tr -match '^<header\b[^>]*>\s*</header>$') { continue }
    if ($tr -match '^<p\b[^>]*>\s*</p>$') { continue }

    $cur = $ln

    # Assurer relative z-10 sur les conteneurs max-w-* et sections
    if ($cur -match 'className="([^"]*(?:max-w-(?:3xl|4xl|5xl|6xl|7xl)|rounded-xl\s+border)[^"]*)"') {
      $cls = $matches[1]
      if (-not ($cls -match '\brelative\b')) { $cls = "relative " + $cls }
      if (-not ($cls -match '\bz-(?:10|20|30)\b')) { $cls = $cls + " z-10" }
      $cur = $cur.Replace($matches[0], ('className="{0}"' -f $cls))
    }

    # Fonds pleins / tres nets sur les cartes et encadres
    $cur = $cur.Replace('bg-slate-900/90', 'bg-slate-950')
    $cur = $cur.Replace('bg-slate-900/85', 'bg-slate-950')
    $cur = $cur.Replace('bg-amber-950/20', 'bg-slate-950')
    $cur = $cur.Replace('text-amber-200/90', 'text-amber-100')
    $cur = [regex]::Replace($cur, '\btext-(?:slate|gray|zinc|neutral)-(?:300|400|500|600|700|800|900|950)(?:/\d+)?\b', 'text-slate-100')
    $cur = [regex]::Replace($cur, '\bopacity-(?:[1-9]0|95)\b', 'opacity-100')

    $filtered.Add($cur)
  }

  $finalText = (($filtered.ToArray()) -join "`n") + "`n"
  $finalText = [regex]::Replace($finalText, 'opacity:\s*0\.\d+\s*;?', '')
  # Nettoyer un eventuel <header ...>\s*</header> multi-lignes vide
  $finalText = [regex]::Replace($finalText, '<header\b[^>]*>\s*</header>\s*\n?', '')

  [System.IO.File]::WriteAllText($fp, $finalText, $utf8NoBom)
  Write-Host "OK - $k corrige." -ForegroundColor Green
}

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green