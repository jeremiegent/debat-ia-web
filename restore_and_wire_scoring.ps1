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

# 1. S'assurer que useEffect et useRef sont importes
$neededHooks = New-Object System.Collections.Generic.List[string]
if ($raw -notmatch '\buseEffect\b') { $neededHooks.Add("useEffect") }
if ($raw -notmatch '\buseRef\b') { $neededHooks.Add("useRef") }
if ($neededHooks.Count -gt 0) {
  $hookList = $neededHooks -join ", "
  $useClientPattern = '^("use client";?\s*\n|''use client'';?\s*\n)'
  if ($raw -match $useClientPattern) {
    $raw = [regex]::Replace($raw, $useClientPattern, '$1import { ' + $hookList + ' } from "react";' + "`n", 1)
  } else {
    $raw = 'import { ' + $hookList + ' } from "react";' + "`n" + $raw
  }
}

# 2. S'assurer que les helpers de scoring sont importes depuis @/lib/scoring
if (-not $raw.Contains("buildOrchestratorScoringPrompt")) {
  $scoringImportTarget = 'from "@/lib/scoring";'
  if ($raw.Contains($scoringImportTarget)) {
    $raw = [regex]::Replace(
      $raw,
      'import\s*\{([^}]+)\}\s*from\s*"@/lib/scoring";',
      'import { buildOrchestratorScoringPrompt, normalizePersuasionShares, parseOrchestratorSharesFromText, persistDebateEvaluation, $1 } from "@/lib/scoring";',
      1
    )
  } else {
    $raw = 'import { buildOrchestratorScoringPrompt, normalizePersuasionShares, parseOrchestratorSharesFromText, persistDebateEvaluation } from "@/lib/scoring";' + "`n" + $raw
  }
}

# 3. Ajouter les etats locaux du scoring juste avant le dernier "  return ("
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

$scoringBlock = @'
  const [lastPersuasionScores, setLastPersuasionScores] = useState<Array<{ model_id: string; persuasion_share: number; points_awarded: number; rationale?: string | null }>>([]);
  const [scoringStatus, setScoringStatus] = useState<string>("");
  const scoredSessionRef = useRef<string>("");

  async function finalizeDebatePersuasionScoring(params: {
    sessionKey: string;
    topicText: string;
    synthesisText: string;
    participantIds: string[];
    orchestratorId: string;
    modeValue: string;
    distinctOnly: boolean;
  }) {
    if (!params.sessionKey || scoredSessionRef.current === params.sessionKey) return;
    if (!params.participantIds || params.participantIds.length === 0) return;
    scoredSessionRef.current = params.sessionKey;
    setScoringStatus("scoring");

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

      setScoringStatus(persisted.ok ? "saved" : "error");
    } catch {
      setScoringStatus("error");
    }
  }

  useEffect(() => {
    // autoTriggerPersuasionScoring
    const isRunning = typeof running === "boolean" ? running : false;
    if (isRunning) return;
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
      modeValue: typeof mode === "string" ? mode : "debate",
      distinctOnly: typeof distinctModelsOnly === "boolean" ? distinctModelsOnly : true,
    });
  });
'@ -replace "`r`n", "`n"

$scoringBlock = $scoringBlock.Replace("__COLLECTOR__", ($collectorLines -join "`n")).Replace("__TOPIC_PICK__", $topicPick)

if (-not $raw.Contains("async function finalizeDebatePersuasionScoring(")) {
  $lastReturnIdx = $raw.LastIndexOf("  return (")
  if ($lastReturnIdx -gt 0) {
    $raw = $raw.Insert($lastReturnIdx, $scoringBlock + "`n`n")
    Write-Host "OK - finalizeDebatePersuasionScoring et useEffect injectes dans src/app/page.tsx." -ForegroundColor Green
  } else {
    throw "Point d'insertion '  return (' introuvable dans src/app/page.tsx"
  }
}

# 4. Ajouter l'affichage des points sur 100 avant </footer> si absent
if (-not $raw.Contains("lastPersuasionScores.length > 0")) {
  $cardBlock = @'
        {lastPersuasionScores.length > 0 && (
          <section className="mx-auto mt-6 w-full max-w-6xl rounded-2xl border border-slate-800 bg-slate-900/80 p-5 text-slate-100">
            <div className="mb-3 flex items-center justify-between">
              <h2 className="text-sm font-semibold uppercase tracking-wider text-indigo-300">
                {trDb("home.scoring_pool_label")}
              </h2>
              <span className="text-xs text-slate-400">
                {scoringStatus === "saved" ? "Hall of Fame" : scoringStatus}
              </span>
            </div>
            <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
              {lastPersuasionScores.map((item) => (
                <div key={item.model_id} className="rounded-xl border border-slate-800 bg-slate-950/70 p-3.5">
                  <div className="flex items-center justify-between gap-2">
                    <span className="truncate font-mono text-xs font-semibold text-slate-100">{item.model_id}</span>
                    <span className="rounded-md bg-indigo-500/20 px-2 py-0.5 text-xs font-bold text-indigo-300">
                      {item.points_awarded.toFixed(2)} pts ({item.persuasion_share.toFixed(1)}%)
                    </span>
                  </div>
                  {item.rationale && (
                    <p className="mt-2 text-xs leading-relaxed text-slate-300">{item.rationale}</p>
                  )}
                </div>
              ))}
            </div>
          </section>
        )}
'@ -replace "`r`n", "`n"

  $footerMatch = [regex]::Match($raw, '<footer\b')
  if ($footerMatch.Success) {
    $raw = $raw.Insert($footerMatch.Index, $cardBlock + "`n        ")
    Write-Host "OK - Carte des points sur 100 ajoutee avant </footer>." -ForegroundColor Green
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)

$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green