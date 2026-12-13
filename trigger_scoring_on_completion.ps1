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

$homePath = $pages["home"]
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. S'assurer que useEffect est importe depuis "react"
if ($raw -notmatch '\buseEffect\b') {
  $raw = 'import { useEffect } from "react";' + "`n" + $raw
}

# 2. Ajouter le declenchement automatique en fin de session juste apres finalizeDebatePersuasionScoring
if (-not $raw.Contains("autoTriggerPersuasionScoring")) {
  $anchor = "  const returnIdxAnchor = true;"
  $effectBlock = @'

  useEffect(() => {
    // autoTriggerPersuasionScoring
    if (running) return;
    const synthCandidate =
      typeof synthesis === "string" ? synthesis :
      typeof finalSynthesis === "string" ? finalSynthesis :
      "";
    const cleanSynth = synthCandidate.trim();
    if (!cleanSynth) return;

    const topicCandidate =
      typeof topic === "string" && topic.trim() ? topic.trim() :
      typeof debateTopic === "string" && debateTopic.trim() ? debateTopic.trim() :
      "Session";

    const candidateModels: string[] = [];
    if (Array.isArray(selectedParticipantModels)) {
      for (const m of selectedParticipantModels) {
        if (typeof m === "string" && m.trim()) candidateModels.push(m.trim());
      }
    }
    if (candidateModels.length === 0 && Array.isArray(turns)) {
      for (const t of turns) {
        const mid = (t as { model?: string; model_id?: string })?.model_id || (t as { model?: string })?.model;
        if (typeof mid === "string" && mid.trim() && !candidateModels.includes(mid.trim())) {
          candidateModels.push(mid.trim());
        }
      }
    }
    if (candidateModels.length === 0) return;

    const sessionKey = `${topicCandidate.slice(0, 80)}::${cleanSynth.length}::${candidateModels.join(",")}`;
    void finalizeDebatePersuasionScoring({
      sessionKey,
      topicText: topicCandidate,
      synthesisText: cleanSynth,
      participantIds: candidateModels,
      orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
      modeValue: arenaMode,
      distinctOnly: distinctModelsOnly,
    });
  }, [running]);
'@ -replace "`r`n", "`n"

  $targetFn = "  async function finalizeDebatePersuasionScoring("
  $fnIdx = $raw.IndexOf($targetFn)
  if ($fnIdx -gt 0) {
    $raw = $raw.Insert($fnIdx, $effectBlock + "`n`n")
    Write-Host "OK - Declenchement automatique de finalizeDebatePersuasionScoring ajoute." -ForegroundColor Green
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green