$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Remplacements directs par chaine (insensibles aux retours a la ligne dans les attributs)
$directMap = [ordered]@{
  'RéfÃ©rentiel'                        = 'Référentiel'
  'modÃ¨les'                            = 'modèles'
  '>Orchestrateur<'                     = '>{tDb("arena.orchestrator_label", "Orchestrateur")}<'
  '>Automatique (dynamique)<'           = '>{tDb("arena.orch_mode_auto", "Automatique (dynamique)")}<'
  '>Choix manuel du LLM orchestrateur<' = '>{tDb("arena.orch_mode_manual", "Choix manuel du LLM orchestrateur")}<'
  '>Modèle orchestrateur<'              = '>{tDb("arena.orch_model_label", "Modèle orchestrateur")}<'
  '>Surprends-moi !<'                    = '>{tDb("arena.surprise_me", "Surprends-moi !")}<'
  '>Actualiser modèles<'                = '>{tDb("arena.refresh_models", "Actualiser modèles")}<'
  '>Actualisation...<'                  = '>{tDb("arena.refreshing_models", "Actualisation...")}<'
  '>Référentiel<'                       = '>{tDb("arena.taxonomy_ref", "Référentiel")}<'
}

foreach ($key in $directMap.Keys) {
  $raw = $raw.Replace($key, $directMap[$key])
}

# 2. Ajouter autoComplete="current-password" sur tout <input ... type="password" ... /> multi-lignes
$raw = [regex]::Replace(
  $raw,
  '(?s)<input(?![^>]*\bautoComplete=)([^>]*?\btype="password"[^>]*?)/>',
  '<input$1 autoComplete="current-password" />'
)

# 3. Supprimer le POST /api/debate qui provoque le 400 Bad Request dans finalizeDebatePersuasionScoring
$raw = [regex]::Replace(
  $raw,
  '(?ms)\s*try \{\s*const \{ data: sessionData \} = await supabase\.auth\.getSession\(\);[\s\S]*?catch \{\s*// Repli sur la repartition normalisee sur 100 points\s*\}',
  "`n      // Repli direct sur la repartition normalisee sur 100 points sans appel /api/debate non supporte"
)

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Libelles orchestrateur, autocomplete et suppression du 400 /api/debate appliques." -ForegroundColor Green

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