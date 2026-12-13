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

function Remove-TaggedModule([string]$content) {
  $startTag = "// === SCORING_MODULE_START ==="
  $endTag = "// === SCORING_MODULE_END ==="
  $cur = $content
  while ($cur.Contains($startTag)) {
    $sIdx = $cur.IndexOf($startTag)
    $lineStart = $cur.LastIndexOf("`n", $sIdx)
    if ($lineStart -lt 0) { $lineStart = 0 } else { $lineStart = $lineStart + 1 }
    $eIdx = $cur.IndexOf($endTag, $sIdx)
    if ($eIdx -lt 0) { break }
    $lineEnd = $cur.IndexOf("`n", $eIdx)
    if ($lineEnd -lt 0) { $lineEnd = $cur.Length } else { $lineEnd = $lineEnd + 1 }
    $cur = $cur.Remove($lineStart, $lineEnd - $lineStart)
  }
  return $cur
}

function Remove-FunctionDeclaration([string]$content, [string]$fnName) {
  $cur = $content
  $pattern = 'async\s+function\s+' + [regex]::Escape($fnName) + '\s*\('
  $guard = 0
  while ($guard -lt 10) {
    $guard++
    $m = [regex]::Match($cur, $pattern)
    if (-not $m.Success) { break }

    $lineStart = $cur.LastIndexOf("`n", $m.Index)
    if ($lineStart -lt 0) { $lineStart = 0 } else { $lineStart = $lineStart + 1 }

    $braceOpen = $cur.IndexOf("{", $m.Index)
    if ($braceOpen -lt 0) { break }

    $depth = 0
    $braceClose = -1
    for ($i = $braceOpen; $i -lt $cur.Length; $i++) {
      $ch = $cur[$i]
      if ($ch -eq "{") { $depth++ }
      elseif ($ch -eq "}") {
        $depth--
        if ($depth -eq 0) {
          $braceClose = $i
          break
        }
      }
    }
    if ($braceClose -lt 0) { break }

    $endPos = $braceClose + 1
    if ($endPos -lt $cur.Length -and $cur[$endPos] -eq "`n") { $endPos++ }
    $cur = $cur.Remove($lineStart, $endPos - $lineStart)
  }
  return $cur
}

$homePath = $pages["home"]
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# Afficher un apercu autour de la ligne 227 avant nettoyage
$previewLines = $raw -split "`n"
Write-Host "--- Apercu lignes 218-235 avant nettoyage ---" -ForegroundColor Cyan
for ($i = [Math]::Max(0, 217); $i -lt [Math]::Min($previewLines.Count, 235); $i++) {
  Write-Host ("  {0}: {1}" -f ($i + 1), $previewLines[$i])
}

# 1. Nettoyer les modules balises, les declarations de fonction et les residus orphelins
$raw = Remove-TaggedModule $raw
$raw = Remove-FunctionDeclaration $raw "finalizeDebatePersuasionScoring"

# Supprimer tout fragment d'ancien bloc contenant "__triggerScoringTest" ou "if (!synthesisText || participantIds.length === 0)"
while ($raw.Contains("__triggerScoringTest")) {
  $tIdx = $raw.IndexOf("__triggerScoringTest")
  $lineStart = $raw.LastIndexOf("`n", $tIdx)
  if ($lineStart -lt 0) { $lineStart = 0 } else { $lineStart = $lineStart + 1 }
  $endMarker = 'console.log("[scoring] Appel finalizeDebatePersuasionScoring'
  $eIdx = $raw.IndexOf($endMarker, $tIdx)
  if ($eIdx -lt 0) {
    $lineEnd = $raw.IndexOf("`n", $tIdx)
    if ($lineEnd -lt 0) { $lineEnd = $raw.Length } else { $lineEnd = $lineEnd + 1 }
    $raw = $raw.Remove($lineStart, $lineEnd - $lineStart)
  } else {
    $afterCall = $raw.IndexOf(");", $eIdx)
    if ($afterCall -ge 0) {
      $closeEffect = $raw.IndexOf("});", $afterCall)
      if ($closeEffect -ge 0) {
        $lineEnd = $raw.IndexOf("`n", $closeEffect)
        if ($lineEnd -lt 0) { $lineEnd = $raw.Length } else { $lineEnd = $lineEnd + 1 }
        $raw = $raw.Remove($lineStart, $lineEnd - $lineStart)
        continue
      }
    }
    break
  }
}

$raw = [regex]::Replace(
  $raw,
  '(?m)^[ \t]*const \[lastPersuasionScores, setLastPersuasionScores\][^\r\n]*\r?\n[ \t]*const \[scoringStatus, setScoringStatus\][^\r\n]*\r?\n[ \t]*const scoredSessionRef = useRef[^\r\n]*\r?\n',
  ""
)
$raw = [regex]::Replace($raw, '(?m)^[ \t]*\},\s*\[running\];\s*\r?\n', "")
# Supprimer toute ligne "}" orpheline juste avant "if (isRunning) return;"
$raw = [regex]::Replace($raw, '(?m)^[ \t]*\}\s*\r?\n(?=[ \t]*if \(isRunning\) return;)', "")

# 2. Verifier les imports react et @/lib/scoring
if ($raw -notmatch '\buseEffect\b' -or $raw -notmatch '\buseRef\b') {
  $useClientPattern = '^("use client";?\s*\n|''use client'';?\s*\n)'
  if ($raw -match $useClientPattern) {
    $raw = [regex]::Replace($raw, $useClientPattern, '$1import { useEffect, useRef } from "react";' + "`n", 1)
  } else {
    $raw = 'import { useEffect, useRef } from "react";' + "`n" + $raw
  }
}

if (-not $raw.Contains("buildOrchestratorScoringPrompt")) {
  $raw = 'import { buildOrchestratorScoringPrompt, parseOrchestratorSharesFromText, persistDebateEvaluation } from "@/lib/scoring";' + "`n" + $raw
}

# 3. Collecter les variables d'etat presentes dans le fichier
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

$modeExpr = '"debate"'
if ($declared.ContainsKey("arenaMode")) {
  $modeExpr = 'arenaMode'
} elseif ($declared.ContainsKey("mode")) {
  $modeExpr = '(typeof mode === "string" && (mode === "debate" || mode === "duel" || mode === "multi_duel") ? mode : "debate")'
}

$scoringBlock = @'
  // === SCORING_MODULE_START ===
  const [lastPersuasionScores, setLastPersuasionScores] = useState<Array<{ model_id: string; persuasion_share: number; points_awarded: number; rationale?: string | null }>>([]);
  const [scoringStatus, setScoringStatus] = useState<string>("");
  const scoredSessionRef = useRef<string>("");

  async function finalizeDebatePersuasionScoring(params: {
    sessionKey: string;
    topicText: string;
    synthesisText: string;
    participantIds: string[];
    orchestratorId: string;
    modeValue: "debate" | "duel" | "multi_duel";
    distinctOnly: boolean;
  }) {
    if (!params.sessionKey || scoredSessionRef.current === params.sessionKey) return;
    if (!params.participantIds || params.participantIds.length === 0) return;
    scoredSessionRef.current = params.sessionKey;
    setScoringStatus("scoring");
    console.log("[scoring] Demarrage evaluation 100 pts :", params.sessionKey, params.participantIds);

    try {
      const prompt = buildOrchestratorScoringPrompt({
        topic: params.topicText,
        synthesis: params.synthesisText,
        participants: params.participantIds.map((mId) => ({
          model_id: mId,
          argumentsSummary: params.synthesisText || params.topicText,
        })),
        roundIndex: 1,
      });

      let rawEvalText = "";
      try {
        const res = await fetch("/api/debate", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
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

      const parsedScores = parseOrchestratorSharesFromText(
        rawEvalText,
        params.participantIds,
        1,
        100
      );

      setLastPersuasionScores(
        parsedScores.map((s) => ({
          model_id: s.model_id,
          persuasion_share: s.persuasion_share,
          points_awarded: s.points_awarded,
          rationale: s.rationale,
        }))
      );

      const supabase = createClient();
      const persisted = await persistDebateEvaluation(supabase, {
        sessionKey: params.sessionKey,
        mode: params.modeValue || "debate",
        topic: params.topicText,
        orchestratorModel: params.orchestratorId || "auto",
        distinctModelsOnly: Boolean(params.distinctOnly),
        totalPointsPool: 100,
        synthesis: params.synthesisText,
        scores: parsedScores.map((s) => ({
          round_index: s.round_index,
          role: "participant",
          stance: s.stance ?? null,
          model_id: s.model_id,
          provider: s.provider ?? null,
          persuasion_share: s.persuasion_share,
          points_awarded: s.points_awarded,
          rationale: s.rationale ?? null,
        })),
      });

      console.log("[scoring] Persistance Supabase :", persisted);
      setScoringStatus(persisted.ok ? "saved" : "error");
    } catch (err) {
      console.error("[scoring] Erreur scoring :", err);
      setScoringStatus("error");
    }
  }

  useEffect(() => {
    const isRunning = typeof running === "boolean" ? running : false;
__COLLECTOR__
    const participantIds: string[] = [];
    let synthesisText = "";
    for (const arr of allArrays) {
      for (const entry of arr) {
        const plainStr = asText(entry);
        if (plainStr) {
          if (plainStr.toLowerCase().includes("synth") || plainStr.toLowerCase().includes("conclusion")) {
            synthesisText = plainStr;
          }
          continue;
        }
        if (entry && typeof entry === "object") {
          const rec = entry as Record<string, unknown>;
          const roleStr = (asText(rec.role) || asText(rec.kind) || asText(rec.type)).toLowerCase();
          const labelStr = (asText(rec.label) || asText(rec.title)).toLowerCase();
          const textVal = asText(rec.content) || asText(rec.text) || asText(rec.message) || asText(rec.body);
          const mVal = asText(rec.model_id) || asText(rec.model) || asText(rec.modelName);
          if (mVal && !roleStr.includes("orchestrator") && !labelStr.includes("orchestrator") && !participantIds.includes(mVal)) {
            participantIds.push(mVal);
          }
          if (textVal && (roleStr.includes("synthesis") || roleStr.includes("orchestrator") || labelStr.includes("synth") || labelStr.includes("orchestrator"))) {
            synthesisText = textVal;
          }
        }
      }
    }
    if (!synthesisText && allStrings.length > 0) {
      synthesisText = allStrings[allStrings.length - 1];
    }
    if (!synthesisText) {
      for (let i = allArrays.length - 1; i >= 0 && !synthesisText; i--) {
        const a = allArrays[i];
        for (let j = a.length - 1; j >= 0; j--) {
          const el = a[j];
          if (el && typeof el === "object") {
            const rec = el as Record<string, unknown>;
            const c = asText(rec.content) || asText(rec.text);
            if (c.length > 80) { synthesisText = c; break; }
          }
        }
      }
    }
    if (typeof window !== "undefined") {
      (window as unknown as Record<string, unknown>).__triggerScoringTest = () => {
        scoredSessionRef.current = "";
        const modelsFallback = participantIds.length > 0 ? participantIds : ["meta/muse-ember-1.1:free", "liquid/lfm-3-1.7b:free"];
        const synthFallback = synthesisText || document.body.innerText.slice(-1200);
        void finalizeDebatePersuasionScoring({
          sessionKey: `manual-test::${Date.now()}`,
          topicText: __TOPIC_PICK__,
          synthesisText: synthFallback,
          participantIds: modelsFallback,
          orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
          modeValue: __MODE_EXPR__,
          distinctOnly: typeof distinctModelsOnly === "boolean" ? distinctModelsOnly : true,
        });
      };
    }
    if (isRunning) return;
    if (!synthesisText || participantIds.length === 0) {
      console.log("[scoring] En attente :", { hasSynth: Boolean(synthesisText), participantsCount: participantIds.length, arraysCount: allArrays.length });
      return;
    }
    const topicCandidate = __TOPIC_PICK__;
    const sessionKey = `${topicCandidate.slice(0, 80)}::${synthesisText.length}::${participantIds.join(",")}`;
    console.log("[scoring] Appel finalizeDebatePersuasionScoring :", sessionKey);
    void finalizeDebatePersuasionScoring({
      sessionKey,
      topicText: topicCandidate,
      synthesisText,
      participantIds,
      orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
      modeValue: __MODE_EXPR__,
      distinctOnly: typeof distinctModelsOnly === "boolean" ? distinctModelsOnly : true,
    });
  });
  // === SCORING_MODULE_END ===
'@ -replace "`r`n", "`n"

$scoringBlock = $scoringBlock.Replace("__COLLECTOR__", ($collectorLines -join "`n")).Replace("__TOPIC_PICK__", $topicPick).Replace("__MODE_EXPR__", $modeExpr)

$insertIdx = $raw.LastIndexOf("`n  return (")
if ($insertIdx -lt 0) {
  $insertIdx = $raw.LastIndexOf("  return (")
}
if ($insertIdx -lt 0) {
  throw "Point d'insertion '  return (' introuvable dans src/app/page.tsx"
}

$raw = $raw.Insert($insertIdx, "`n" + $scoringBlock + "`n")

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx nettoye et mis a jour." -ForegroundColor Green

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green