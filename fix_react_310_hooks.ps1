$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

$startTag = "// === SCORING_MODULE_START ==="
$endTag = "// === SCORING_MODULE_END ==="
$sIdx = $raw.IndexOf($startTag)
$eIdx = if ($sIdx -ge 0) { $raw.IndexOf($endTag, $sIdx) } else { -1 }

if ($sIdx -ge 0 -and $eIdx -gt $sIdx) {
  $modLineStart = $raw.LastIndexOf("`n", $sIdx)
  if ($modLineStart -lt 0) { $modLineStart = 0 } else { $modLineStart = $modLineStart + 1 }
  $modLineEnd = $raw.IndexOf("`n", $eIdx)
  if ($modLineEnd -lt 0) { $modLineEnd = $raw.Length } else { $modLineEnd = $modLineEnd + 1 }

  # Retirer l'ancien bloc insere tardivement avant le dernier return (
  $rawWithoutMod = $raw.Remove($modLineStart, $modLineEnd - $modLineStart)

  # Trouver la fin du dernier hook useState / useRef / useEffect existant dans le composant
  $hookMatches = [regex]::Matches($rawWithoutMod, '(?m)^[ \t]*(?:const\s+\[[^\]]+\]\s*=\s*useState|const\s+[A-Za-z0-9_]+\s*=\s*useRef|useEffect\()')
  $anchorPos = -1
  if ($hookMatches.Count -gt 0) {
    $lastHookMatch = $hookMatches[$hookMatches.Count - 1]
    $searchFrom = $lastHookMatch.Index
    # Trouver la fin de la declaration ou de l'appel useEffect
    $semiIdx = $rawWithoutMod.IndexOf(";", $searchFrom)
    $effectEndIdx = $rawWithoutMod.IndexOf("});", $searchFrom)
    if ($lastHookMatch.Value.TrimStart().StartsWith("useEffect") -and $effectEndIdx -gt $searchFrom) {
      $nl = $rawWithoutMod.IndexOf("`n", $effectEndIdx)
      $anchorPos = if ($nl -ge 0) { $nl + 1 } else { $rawWithoutMod.Length }
    } elseif ($semiIdx -gt $searchFrom) {
      $nl = $rawWithoutMod.IndexOf("`n", $semiIdx)
      $anchorPos = if ($nl -ge 0) { $nl + 1 } else { $rawWithoutMod.Length }
    }
  }

  $cleanMod = @'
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
        distinctModelsOnly: true,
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
    const asText = (v: unknown): string => (typeof v === "string" ? v.trim() : "");
    const asArr = (v: unknown): unknown[] => (Array.isArray(v) ? v : []);
    const allArrays: unknown[][] = [];
    const allStrings: string[] = [];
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

    if (typeof window !== "undefined") {
      (window as unknown as Record<string, unknown>).__triggerScoringTest = () => {
        scoredSessionRef.current = "";
        const modelsFallback = participantIds.length > 0 ? participantIds : ["meta/muse-ember-1.1:free", "liquid/lfm-3-1.7b:free"];
        const synthFallback = synthesisText || document.body.innerText.slice(-1200);
        void finalizeDebatePersuasionScoring({
          sessionKey: `manual-test::${Date.now()}`,
          topicText: typeof topic === "string" && topic.trim() ? topic.trim() : "Session",
          synthesisText: synthFallback,
          participantIds: modelsFallback,
          orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
          modeValue: "debate",
          distinctModelsOnly: true,
        });
      };
    }

    if (isRunning) return;
    if (!synthesisText || participantIds.length === 0) {
      return;
    }
    const topicCandidate = typeof topic === "string" && topic.trim() ? topic.trim() : "Session";
    const sessionKey = `${topicCandidate.slice(0, 80)}::${synthesisText.length}::${participantIds.join(",")}`;
    void finalizeDebatePersuasionScoring({
      sessionKey,
      topicText: topicCandidate,
      synthesisText,
      participantIds,
      orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
      modeValue: "debate",
      distinctModelsOnly: true,
    });
  });
  // === SCORING_MODULE_END ===
'@ -replace "`r`n", "`n"

  if ($anchorPos -gt 0) {
    $raw = $rawWithoutMod.Insert($anchorPos, "`n" + $cleanMod + "`n")
  } else {
    $lastRet = $rawWithoutMod.LastIndexOf("`n  return (")
    $raw = if ($lastRet -gt 0) { $rawWithoutMod.Insert($lastRet, "`n" + $cleanMod + "`n") } else { $rawWithoutMod }
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Module de scoring repositionne proprement dans src/app/page.tsx." -ForegroundColor Green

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