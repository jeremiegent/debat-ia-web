$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Nettoyer les chaines UTF-8 mal decodees dans les fallbacks tDb
$raw = $raw.Replace('1 Ã¢â‚¬â€ Cadrage...', '1 — Cadrage...')
$raw = $raw.Replace('DÃ©terminÃ©e Ã  partir de votre sujet au lancement', 'Déterminée à partir de votre sujet au lancement')
$raw = $raw.Replace('RÃ©fÃ©rentiel', 'Référentiel')
$raw = $raw.Replace('ModÃ¨le orchestrateur', 'Modèle orchestrateur')
$raw = $raw.Replace('Actualiser modÃ¨les', 'Actualiser modèles')
$raw = $raw.Replace('Ã‰valuation de force de persuasion', 'Évaluation de force de persuasion')
$raw = $raw.Replace('RÃ©ponse vide du serveur', 'Réponse vide du serveur')
$raw = $raw.Replace('RÃ©ponse JSON invalide', 'Réponse JSON invalide')
$raw = $raw.Replace('chargement du dÃ©bat', 'chargement du débat')
$raw = $raw.Replace('chargement dÃ©bat', 'chargement débat')

# 2. Ajouter autoComplete="current-password" sur l'input password du formulaire de connexion
$raw = [regex]::Replace(
  $raw,
  '(<input(?![^>]*\bautoComplete\b)[\s\S]*?\btype="password"[\s\S]*?/>)',
  {
    param($m)
    $tag = $m.Value
    if ($tag -match '\s*/>$') {
      [regex]::Replace($tag, '\s*/>$', ' autoComplete="current-password" />')
    } else {
      $tag
    }
  }
)

# 3. Supprimer le fetch("/api/debate") qui retourne 400 dans finalizeDebatePersuasionScoring
$raw = [regex]::Replace(
  $raw,
  '(?ms)\s*let rawEvalText = "";\s*try \{\s*const \{ data: sessionData \} = await supabase\.auth\.getSession\(\);[\s\S]*?catch \{\s*// Repli normalise sur 100 points\s*\}',
  "`n      const rawEvalText = `"`";"
)

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx nettoye (UTF-8, autoComplete et appel /api/debate 400 retire)." -ForegroundColor Green

# 4. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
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