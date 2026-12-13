$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Nettoyer les chaines UTF-8 mal decodees via expressions regulieres ASCII
$raw = [regex]::Replace($raw, '1\s+[^\w\r\n]+\s+Cadrage\.\.\.', '1 - Cadrage...')
$raw = [regex]::Replace($raw, 'D[^\r\n]*termin[^\r\n]*partir de votre sujet au lancement', 'Determinee a partir de votre sujet au lancement')
$raw = [regex]::Replace($raw, 'R[^\s"''<]+rentiel', 'Referentiel')
$raw = [regex]::Replace($raw, 'Mod[^\s"''<]+le orchestrateur', 'Modele orchestrateur')
$raw = [regex]::Replace($raw, 'Actualiser mod[^\s"''<]+les', 'Actualiser modeles')
$raw = [regex]::Replace($raw, '[^\s"''<]+valuation de force de persuasion', 'Evaluation de force de persuasion')
$raw = [regex]::Replace($raw, 'R[^\s"''<]+ponse vide du serveur', 'Reponse vide du serveur')
$raw = [regex]::Replace($raw, 'R[^\s"''<]+ponse JSON invalide', 'Reponse JSON invalide')
$raw = [regex]::Replace($raw, 'chargement (?:du )?d[^\s"''<]+bat', 'chargement du debat')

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

# 3. Retirer l'appel POST /api/debate qui retourne 400 dans finalizeDebatePersuasionScoring
$raw = [regex]::Replace(
  $raw,
  '(?ms)\s*let rawEvalText = "";\s*try \{\s*const \{ data: sessionData \} = await supabase\.auth\.getSession\(\);[\s\S]*?catch \{\s*// Repli normalise sur 100 points\s*\}',
  "`n      const rawEvalText = `"`";"
)

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx nettoye et mis a jour." -ForegroundColor Green

# 4. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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
    $line = '  "' + $key + '": "' + (Format-BerlinDateTime $lw) + '",'
    $tsLines += $line
  } else {
    $line = '  "' + $key + '": "",'
    $tsLines += $line
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green