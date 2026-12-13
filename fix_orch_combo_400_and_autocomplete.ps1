$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. Nettoyer d'eventuels caracteres mal decodes dans les fallbacks tDb
$raw = $raw.Replace('RéfÃ©rentiel', 'Référentiel')
$raw = $raw.Replace('modÃ¨les', 'modèles')
$raw = $raw.Replace('modÃ‰les', 'modèles')

# 2. Ajouter autoComplete="current-password" de facon fiable sur le champ password
$raw = [regex]::Replace(
  $raw,
  '<input(?![^>]*autoComplete=)([^>]*type="password"[^>]*)/>',
  '<input$1 autoComplete="current-password" />'
)
$raw = [regex]::Replace(
  $raw,
  '<input(?![^>]*autoComplete=)([^>]*placeholder="[^"]*"[^>]*type="password"[^>]*)/>',
  '<input$1 autoComplete="current-password" />'
)

# 3. Forcer l'appel tDb sur la combo Orchestrateur (label, auto, manual, modele)
$raw = $raw.Replace(
  '<label htmlFor="orchModeSelect" className="block text-xs text-slate-400 mb-1">',
  '<label htmlFor="orchModeSelect" className="block text-xs text-slate-400 mb-1">'
)
$raw = [regex]::Replace(
  $raw,
  '(<label htmlFor="orchModeSelect"[^>]*>\s*)Orchestrateur(\s*</label>)',
  '$1{tDb("arena.orchestrator_label", "Orchestrateur")}$2'
)
$raw = [regex]::Replace(
  $raw,
  '(<option value="auto">\s*)Automatique \(dynamique\)(\s*</option>)',
  '$1{tDb("arena.orch_mode_auto", "Automatique (dynamique)")}$2'
)
$raw = [regex]::Replace(
  $raw,
  '(<option value="manual">\s*)Choix manuel du LLM orchestrateur(\s*</option>)',
  '$1{tDb("arena.orch_mode_manual", "Choix manuel du LLM orchestrateur")}$2'
)
$raw = [regex]::Replace(
  $raw,
  '(<label htmlFor="orchModelSelect"[^>]*>\s*)Modèle orchestrateur(\s*</label>)',
  '$1{tDb("arena.orch_model_label", "Modèle orchestrateur")}$2'
)

# 4. Eviter le 400 Bad Request bruyant sur /api/debate si action: "evaluate_persuasion" n'est pas geree par /api/debate
$oldEvalBlock = @'
      try {
        const { data: sessionData } = await supabase.auth.getSession();
        const accessToken = sessionData?.session?.access_token;
        const headers: Record<string, string> = { "Content-Type": "application/json" };
        if (accessToken) headers.Authorization = `Bearer ${accessToken}`;
        const res = await fetch("/api/debate", {
          method: "POST",
          headers,
          body: JSON.stringify({
            action: "evaluate_persuasion",
            topic: params.topicText,
            synthesis: params.synthesisText,
            orchestratorModel: params.orchestratorId,
            participants: params.participantIds,
            prompt,
          }),
        });
        if (res.ok) {
          const data = await res.json();
          rawEvalText = typeof data?.evaluationText === "string"
            ? data.evaluationText
            : typeof data?.text === "string"
              ? data.text
              : JSON.stringify(data ?? {});
        }
      } catch {
        // Repli sur la repartition normalisee sur 100 points
      }
'@ -replace "`r`n", "`n"

$newEvalBlock = @'
      try {
        const { data: sessionData } = await supabase.auth.getSession();
        const accessToken = sessionData?.session?.access_token;
        if (accessToken && params.topicText && params.synthesisText) {
          const res = await fetch("/api/debate", {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              Authorization: `Bearer ${accessToken}`,
            },
            body: JSON.stringify({
              step: "evaluate_persuasion",
              topic: params.topicText,
              synthesis: params.synthesisText,
              orchestratorModel: params.orchestratorId,
              participants: params.participantIds,
              prompt,
            }),
          });
          if (res.ok) {
            const data = await res.json();
            rawEvalText = typeof data?.evaluationText === "string"
              ? data.evaluationText
              : typeof data?.text === "string"
                ? data.text
                : "";
          }
        }
      } catch {
        // Repli sur la repartition normalisee sur 100 points
      }
'@ -replace "`r`n", "`n"

if ($raw.Contains($oldEvalBlock)) {
  $raw = $raw.Replace($oldEvalBlock, $newEvalBlock)
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Combo orchestrateur, autocomplete et appel /api/debate mis a jour." -ForegroundColor Green

# 5. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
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