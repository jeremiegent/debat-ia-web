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

# 1. Nettoyer "Connecte en tant que" / connectedAs sur home et profil
foreach ($k in @("home", "profil")) {
  $fp = $pages[$k]
  if (-not (Test-Path $fp)) { continue }
  $lines = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $out = New-Object System.Collections.Generic.List[string]
  $i = 0
  while ($i -lt $lines.Length) {
    $ln = $lines[$i]
    if ($ln -match '(?i)(connect[ée]\s+en\s+tant\s+que|connectedAs|signed\s+in\s+as)') {
      if ($ln.TrimStart() -match '^<(div|p|span|section)\b' -and -not ($ln -match "</(div|p|span|section)>")) {
        $tag = $matches[1]
        $depth = 0
        while ($i -lt $lines.Length) {
          $depth += ([regex]::Matches($lines[$i], "<$tag\b")).Count - ([regex]::Matches($lines[$i], "</$tag>")).Count
          $i++
          if ($depth -le 0) { break }
        }
        continue
      }
      $i++
      continue
    }
    $out.Add($ln)
    $i++
  }
  [System.IO.File]::WriteAllText($fp, (($out.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Nettoyage session badge sur $k." -ForegroundColor Green
}

# 2. Retirer la barre locale "Retour a l'arene" + select de langue sur guide-cles et documentation, et renforcer le contraste
foreach ($k in @("guide-cles", "documentation", "hall-of-fame")) {
  $fp = $pages[$k]
  if (-not (Test-Path $fp)) { continue }
  $lines = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $out = New-Object System.Collections.Generic.List[string]
  $i = 0

  while ($i -lt $lines.Length) {
    $ln = $lines[$i]
    if (($k -eq "guide-cles" -or $k -eq "documentation") -and $ln.TrimStart() -match '^<div\b') {
      $endPeek = [Math]::Min($lines.Length - 1, $i + 15)
      $blockPeek = ($lines[$i..$endPeek] -join "`n")
      if ($blockPeek -match 'Retour\s+[àa]\s+l.ar[èe]ne' -or $blockPeek -match 'Back\s+to\s+arena' -or ($blockPeek -match '<select\b' -and $blockPeek -match 'href="/"')) {
        $depth = 0
        while ($i -lt $lines.Length) {
          $depth += ([regex]::Matches($lines[$i], '<div\b')).Count - ([regex]::Matches($lines[$i], '</div>')).Count
          $i++
          if ($depth -le 0) { break }
        }
        continue
      }
    }

    $cur = $ln
    $cur = [regex]::Replace($cur, '\bopacity-(?:[1-9]0|95)\b', 'opacity-100')
    $cur = $cur.Replace('text-slate-700', 'text-slate-100')
    $cur = $cur.Replace('text-slate-600', 'text-slate-100')
    $cur = $cur.Replace('text-slate-500', 'text-slate-100')
    $cur = $cur.Replace('text-slate-400', 'text-slate-100')
    $cur = $cur.Replace('text-slate-300', 'text-slate-100')
    $cur = $cur.Replace('bg-slate-900/30', 'bg-slate-900/90')
    $cur = $cur.Replace('bg-slate-900/40', 'bg-slate-900/90')
    $cur = $cur.Replace('bg-slate-900/50', 'bg-slate-900/90')
    $cur = $cur.Replace('bg-slate-900/60', 'bg-slate-900/90')
    $cur = $cur.Replace('bg-slate-950/30', 'bg-slate-950/90')
    $cur = $cur.Replace('bg-slate-950/40', 'bg-slate-950/90')
    $cur = $cur.Replace('bg-slate-950/50', 'bg-slate-950/90')
    $out.Add($cur)
    $i++
  }

  [System.IO.File]::WriteAllText($fp, (($out.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Contraste et barre locale mis a jour sur $k." -ForegroundColor Green
}

# 3. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green