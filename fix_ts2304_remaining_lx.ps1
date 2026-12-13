$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# Remplacer toute reference restante a lx.<prop> par tDb(...)
$lxMap = @{
  "surpriseBtn"         = 'tDb("arena.surprise_me", "Surprends-moi !")'
  "autoClassTitle"      = 'tDb("arena.auto_classification_title", "Classification automatique par l''orchestrateur :")'
  "autoClassHint"       = 'tDb("arena.auto_classification_hint", "Déterminée à partir de votre sujet au lancement")'
  "taxonomyRefLabel"    = 'tDb("arena.taxonomy_ref", "Référentiel")'
  "orchestratorLabel"   = 'tDb("arena.orchestrator_label", "Orchestrateur")'
  "orchModeAuto"        = 'tDb("arena.orch_mode_auto", "Automatique (dynamique)")'
  "orchModeManual"      = 'tDb("arena.orch_mode_manual", "Choix manuel du LLM orchestrateur")'
  "orchModelLabel"      = 'tDb("arena.orch_model_label", "Modèle orchestrateur")'
  "refreshModelsBtn"    = 'tDb("arena.refresh_models", "Actualiser modèles")'
  "refreshingModelsBtn" = 'tDb("arena.refreshing_models", "Actualisation...")'
  "engineNoticeTitle"   = 'tDb("arena.engine_notice_title", "Notification moteur / quota")'
  "persuasionTitle"     = 'tDb("arena.persuasion_title", "Évaluation de force de persuasion")'
  "bestPersuasion"      = 'tDb("arena.best_persuasion", "Meilleure force de persuasion")'
  "persuasionScoreLabel"= 'tDb("arena.persuasion_score", "Force de persuasion")'
  "winnerBadge"         = 'tDb("arena.winner_badge", "Vainqueur")'
  "classifyingProgress" = 'tDb("arena.classifying_progress", "Classification par l''orchestrateur...")'
  "framingProgress"     = 'tDb("arena.framing_progress", "1 — Cadrage...")'
  "scoringProgress"     = 'tDb("arena.scoring_progress", "& notation...")'
}

foreach ($prop in $lxMap.Keys) {
  $raw = [regex]::Replace($raw, '\blx\.' + [regex]::Escape($prop) + '\b', $lxMap[$prop])
}

# Repli generique si une autre propriete lx.<autre> existe
$raw = [regex]::Replace(
  $raw,
  '\blx\.([A-Za-z0-9_]+)\b',
  { param($m) 'tDb("arena.' + $m.Groups[1].Value + '", "' + $m.Groups[1].Value + '")' }
)

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Toutes les references a 'lx' ont ete remplacees par tDb(...) dans src/app/page.tsx." -ForegroundColor Green

# Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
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