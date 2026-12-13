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

# 1. Supprimer les bandeaux/mentions "connecte en tant que" / "signed in as" dans page.tsx et profil/page.tsx
foreach ($targetKey in @("home", "profil")) {
  $fp = $pages[$targetKey]
  if (-not (Test-Path $fp)) { continue }

  $lines = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $out = New-Object System.Collections.Generic.List[string]
  $i = 0

  while ($i -lt $lines.Length) {
    $ln = $lines[$i]
    $tr = $ln.Trim()

    # Supprimer les lignes ou petits blocs contenant "Connecté en tant que" / "Connecte en tant que" / "Signed in as" / "Logged in as"
    if ($tr -match '(?i)(connect[ée]\s+en\s+tant\s+que|signed\s+in\s+as|logged\s+in\s+as)') {
      if ($tr -match '^<(div|p|span)\b' -and -not ($tr -match "</(div|p|span)>$")) {
        $tagName = $matches[1]
        $depth = 0
        while ($i -lt $lines.Length) {
          $openCount = ([regex]::Matches($lines[$i], "<$tagName\b")).Count
          $closeCount = ([regex]::Matches($lines[$i], "</$tagName>")).Count
          $depth += ($openCount - $closeCount)
          $i++
          if ($depth -le 0) { break }
        }
        continue
      }
      $i++
      continue
    }

    # Supprimer un <span> ou <p> qui n'affiche que {userEmail} dans le corps de page (hors ArenaHeader)
    if (-not ($tr -match 'ArenaHeader') -and ($tr -match '\{userEmail\}' -or $tr -match '\{user\.email\}')) {
      if ($tr -match '^<(p|span|div)\b.*?</(p|span|div)>$') {
        $i++
        continue
      }
    }

    $out.Add($ln)
    $i++
  }

  [System.IO.File]::WriteAllText($fp, (($out.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Mention 'connecte en tant que' retiree de $targetKey." -ForegroundColor Green
}

# 2. Aligner l'opacite des textes sur HOF, Documentation et Guide des cles avec le reste de l'application
foreach ($docKey in @("hall-of-fame", "documentation", "guide-cles")) {
  $fp = $pages[$docKey]
  if (-not (Test-Path $fp)) { continue }

  $raw = ([System.IO.File]::ReadAllText($fp, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

  # Remplacer toute classe d'opacite partielle (opacity-30 .. opacity-95) par opacity-100
  $updated = [regex]::Replace($raw, '\bopacity-(?:[1-9]0|95)\b', 'opacity-100')

  # Remplacer les gris tres attenues par des teintes pleines et nettes comme sur les autres pages
  $updated = $updated.Replace('text-slate-600', 'text-slate-200')
  $updated = $updated.Replace('text-slate-500', 'text-slate-100')
  $updated = $updated.Replace('text-slate-400', 'text-slate-100')
  $updated = $updated.Replace('text-zinc-400', 'text-zinc-100')
  $updated = $updated.Replace('text-zinc-500', 'text-zinc-100')
  $updated = $updated.Replace('text-gray-400', 'text-gray-100')
  $updated = $updated.Replace('text-gray-500', 'text-gray-100')

  # S'assurer que les cartes/sections ont un fond sombre propre pour que le texte garde une opacite/contraste francs
  $updated = $updated.Replace('bg-slate-900/40', 'bg-slate-900/85')
  $updated = $updated.Replace('bg-slate-900/50', 'bg-slate-900/85')
  $updated = $updated.Replace('bg-slate-900/60', 'bg-slate-900/90')
  $updated = $updated.Replace('bg-slate-950/40', 'bg-slate-950/85')
  $updated = $updated.Replace('bg-slate-950/50', 'bg-slate-950/85')

  [System.IO.File]::WriteAllText($fp, $updated, $utf8NoBom)
  Write-Host "OK - Opacite des textes alignee sur $docKey." -ForegroundColor Green
}

# 3. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green