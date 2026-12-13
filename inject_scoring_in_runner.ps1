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

$candidateNames = @()
foreach ($k in $declared.Keys) {
  if ($k -match '(?i)(msg|message|turn|round|step|log|item|entry|model|participant|synth|topic|debate|session|result|current|active)') {
    $candidateNames += $k
  }
}

$collectorLines = New-Object System.Collections.Generic.List[string]
$collectorLines.Add('    const asText = (v: unknown): string => (typeof v === "string" ? v.trim() : "");')
$collectorLines.Add('    const asArr = (v: unknown): unknown[] => (Array.isArray(v) ? v : []);')
$collectorLines.Add('    const collectCandidate = (v: unknown, allArrays: unknown[][], allStrings: string[]) => {')
$collectorLines.Add('      const arr = asArr(v);')
$collectorLines.Add('      if (arr.length > 0) allArrays.push(arr);')
$collectorLines.Add('      const txt = asText(v);')
$collectorLines.Add('      if (txt) allStrings.push(txt);')
$collectorLines.Add('    };')
$collectorLines.Add('    const allArrays: unknown[][] = [];')
$collectorLines.Add('    const allStrings: string[] = [];')

foreach ($k in ($candidateNames | Sort-Object)) {
  $collectorLines.Add('    try { collectCandidate(' + $k + ' as unknown, allArrays, allStrings); } catch {}')
}

$topicPick = '"Session"'
foreach ($tc in @("topic", "subject", "debateTopic", "prompt", "question", "inputTopic")) {
  if ($declared.ContainsKey($tc)) {
    $topicPick = 'asText(' + $tc + ' as unknown) || "Session"'
    break
  }
}

# Supprimer tout ancien bloc autoTriggerPersuasionScoring puis l'inserer juste avant finalizeDebatePersuasionScoring
$raw = [regex]::Replace($raw, '\s*useEffect\(\(\) => \{\s*// autoTriggerPersuasionScoring[\s\S]*?\n  \}, \[[^\]]*\]\);\s*', "`n`n")

$newEffect = @(
  '  useEffect(() => {',
  '    // autoTriggerPersuasionScoring',
  '    if (running) return;',
  ($collectorLines -join "`n"),
  '    const participantIds: string[] = [];',
  '    let synthesisText = "";',
  '    for (const arr of allArrays) {',
  '      for (const entry of arr) {',
  '        const plainStr = asText(entry);',
  '        if (plainStr) {',
  '          if (plainStr.toLowerCase().includes("synth") || plainStr.toLowerCase().includes("conclusion")) {',
  '            synthesisText = plainStr;',
  '          }',
  '          continue;',
  '        }',
  '        if (entry && typeof entry === "object") {',
  '          const rec = entry as Record<string, unknown>;',
  '          const roleStr = (asText(rec.role) || asText(rec.kind) || asText(rec.type)).toLowerCase();',
  '          const labelStr = (asText(rec.label) || asText(rec.title)).toLowerCase();',
  '          const textVal = asText(rec.content) || asText(rec.text) || asText(rec.message) || asText(rec.body);',
  '          const mVal = asText(rec.model_id) || asText(rec.model) || asText(rec.modelName);',
  '          if (mVal && !roleStr.includes("orchestrator") && !labelStr.includes("orchestrator") && !participantIds.includes(mVal)) {',
  '            participantIds.push(mVal);',
  '          }',
  '          if (textVal && (roleStr.includes("synthesis") || roleStr.includes("orchestrator") || labelStr.includes("synth") || labelStr.includes("orchestrator"))) {',
  '            synthesisText = textVal;',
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
  '            const c = asText(rec.content) || asText(rec.text);',
  '            if (c.length > 80) { synthesisText = c; break; }',
  '          }',
  '        }',
  '      }',
  '    }',
  '    if (!synthesisText || participantIds.length === 0) {',
  '      console.log("[scoring] En attente :", { hasSynth: Boolean(synthesisText), participantsCount: participantIds.length, arraysCount: allArrays.length });',
  '      return;',
  '    }',
  '    const topicCandidate = ' + $topicPick + ';',
  '    const sessionKey = `${topicCandidate.slice(0, 80)}::${synthesisText.length}::${participantIds.join(",")}`;',
  '    console.log("[scoring] Appel finalizeDebatePersuasionScoring :", sessionKey);',
  '    void finalizeDebatePersuasionScoring({',
  '      sessionKey,',
  '      topicText: topicCandidate,',
  '      synthesisText,',
  '      participantIds,',
  '      orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",',
  '      modeValue: arenaMode,',
  '      distinctOnly: distinctModelsOnly,',
  '    });',
  '  });'
) -join "`n"

$targetFn = "  async function finalizeDebatePersuasionScoring("
$fnIdx = $raw.IndexOf($targetFn)
if ($fnIdx -gt 0) {
  $raw = $raw.Insert($fnIdx, $newEffect + "`n`n")
  Write-Host "OK - useEffect de scoring re-injecte avec succes." -ForegroundColor Green
} else {
  throw "Fonction finalizeDebatePersuasionScoring introuvable dans src/app/page.tsx"
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green