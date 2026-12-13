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

$stateMatches = [regex]::Matches($raw, 'const\s*\[\s*([a-zA-Z0-9_]+)\s*,\s*set([A-Z][a-zA-Z0-9_]*)\s*\]\s*=\s*useState')
$declared = @{}
foreach ($m in $stateMatches) {
  $declared[$m.Groups[1].Value] = $true
}

Write-Host "--- Etats useState detectes dans src/app/page.tsx ---" -ForegroundColor Cyan
Write-Host (($declared.Keys | Sort-Object) -join ", ")

$candidateArrays = @()
foreach ($k in $declared.Keys) {
  if ($k -match '(?i)(msg|message|turn|round|step|log|item|entry|model|participant|synth|topic|debate|session|result)') {
    $candidateArrays += $k
  }
}

# Construire une extraction dynamique de tous les tableaux et chaines pertinents dans la portee du composant
$collectorLines = New-Object System.Collections.Generic.List[string]
$collectorLines.Add('    const allArrays: unknown[][] = [];')
$collectorLines.Add('    const allStrings: string[] = [];')
foreach ($k in ($candidateArrays | Sort-Object)) {
  $collectorLines.Add('    try { const v = ' + $k + '; if (Array.isArray(v)) allArrays.push(v); else if (typeof v === "string" && v.trim()) allStrings.push(v.trim()); } catch {}')
}

$topicPick = '"Session"'
foreach ($tc in @("topic", "subject", "debateTopic", "prompt", "question", "inputTopic")) {
  if ($declared.ContainsKey($tc)) {
    $topicPick = '(typeof ' + $tc + ' === "string" && ' + $tc + '.trim()) ? ' + $tc + '.trim() : "Session"'
    break
  }
}

$effectPattern = '  useEffect\(\(\) => \{\s*// autoTriggerPersuasionScoring[\s\S]*?\n  \}, \[running\]\);'
$newEffect = @(
  '  useEffect(() => {',
  '    // autoTriggerPersuasionScoring',
  '    if (running) return;',
  ($collectorLines -join "`n"),
  '    const participantIds: string[] = [];',
  '    let synthesisText = "";',
  '    for (const arr of allArrays) {',
  '      for (const entry of arr) {',
  '        if (typeof entry === "string" && entry.trim()) {',
  '          if (entry.toLowerCase().includes("synth") || entry.toLowerCase().includes("conclusion")) {',
  '            synthesisText = entry.trim();',
  '          }',
  '          continue;',
  '        }',
  '        if (entry && typeof entry === "object") {',
  '          const rec = entry as Record<string, unknown>;',
  '          const roleStr = typeof rec.role === "string" ? rec.role.toLowerCase() : typeof rec.kind === "string" ? rec.kind.toLowerCase() : typeof rec.type === "string" ? rec.type.toLowerCase() : "";',
  '          const labelStr = typeof rec.label === "string" ? rec.label.toLowerCase() : typeof rec.title === "string" ? rec.title.toLowerCase() : "";',
  '          const textVal = typeof rec.content === "string" ? rec.content : typeof rec.text === "string" ? rec.text : typeof rec.message === "string" ? rec.message : typeof rec.body === "string" ? rec.body : "";',
  '          const mVal = typeof rec.model_id === "string" ? rec.model_id.trim() : typeof rec.model === "string" ? rec.model.trim() : typeof rec.modelName === "string" ? rec.modelName.trim() : "";',
  '          if (mVal && !roleStr.includes("orchestrator") && !labelStr.includes("orchestrator") && !participantIds.includes(mVal)) {',
  '            participantIds.push(mVal);',
  '          }',
  '          if (textVal.trim() && (roleStr.includes("synthesis") || roleStr.includes("orchestrator") || labelStr.includes("synth") || labelStr.includes("orchestrator"))) {',
  '            synthesisText = textVal.trim();',
  '          }',
  '        }',
  '      }',
  '    }',
  '    if (!synthesisText && allStrings.length > 0) {',
  '      synthesisText = allStrings[allStrings.length - 1];',
  '    }',
  '    if (!synthesisText) {',
  '      for (let i = allArrays.length - 1; i >= 0 && !synthesisText; i--) {',
  '        const a = allArrays[i];',
  '        for (let j = a.length - 1; j >= 0; j--) {',
  '          const el = a[j];',
  '          if (el && typeof el === "object") {',
  '            const rec = el as Record<string, unknown>;',
  '            const c = typeof rec.content === "string" ? rec.content : typeof rec.text === "string" ? rec.text : "";',
  '            if (c.trim().length > 80) { synthesisText = c.trim(); break; }',
  '          }',
  '        }',
  '      }',
  '    }',
  '    if (!synthesisText || participantIds.length === 0) {',
  '      console.debug("[scoring] En attente de synthese ou de participants :", { hasSynth: Boolean(synthesisText), participantsCount: participantIds.length });',
  '      return;',
  '    }',
  '    const topicCandidate = ' + $topicPick + ';',
  '    const sessionKey = `${topicCandidate.slice(0, 80)}::${synthesisText.length}::${participantIds.join(",")}`;',
  '    void finalizeDebatePersuasionScoring({',
  '      sessionKey,',
  '      topicText: topicCandidate,',
  '      synthesisText,',
  '      participantIds,',
  '      orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",',
  '      modeValue: arenaMode,',
  '      distinctOnly: distinctModelsOnly,',
  '    });',
  '  }, [running]);'
) -join "`n"

if ([regex]::IsMatch($raw, $effectPattern)) {
  $raw = [regex]::Replace($raw, $effectPattern, $newEffect, 1)
  Write-Host "OK - useEffect de scoring renforce avec extraction multi-etats." -ForegroundColor Green
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green