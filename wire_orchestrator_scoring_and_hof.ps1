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

# 1. Brancher l'evaluation finale par l'orchestrateur dans src/app/page.tsx
$homePath = $pages["home"]
if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$rawHome = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

if (-not $rawHome.Contains("buildOrchestratorScoringPrompt")) {
  $rawHome = $rawHome.Replace(
    'import { buildThreeWayMultiDuelSchedule, normalizePersuasionShares, parseOrchestratorSharesFromText, selectParticipants } from "@/lib/scoring";',
    'import { buildOrchestratorScoringPrompt, buildThreeWayMultiDuelSchedule, normalizePersuasionShares, parseOrchestratorSharesFromText, persistDebateEvaluation, selectParticipants } from "@/lib/scoring";'
  )
}

if (-not $rawHome.Contains("lastPersuasionScores")) {
  $stateAnchor = '  const [arenaMode, setArenaMode] = useState<"debate" | "duel" | "multi_duel">("debate");'
  $stateBlock = @(
    $stateAnchor,
    '  const [lastPersuasionScores, setLastPersuasionScores] = useState<Array<{ model_id: string; persuasion_share: number; points_awarded: number; rationale?: string | null }>>([]);',
    '  const [scoringStatus, setScoringStatus] = useState<string>("");',
    '  const scoredSessionRef = useRef<string>("");'
  ) -join "`n"
  if ($rawHome.Contains($stateAnchor)) {
    $rawHome = $rawHome.Replace($stateAnchor, $stateBlock)
  }
}

if (-not $rawHome.Contains("finalizeDebatePersuasionScoring")) {
  $helperBlock = @'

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
        // Repli automatique sur la repartition normalisee sur 100 points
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
        mode: params.modeValue,
        topic: params.topicText,
        orchestratorModel: params.orchestratorId || "auto",
        distinctModelsOnly: params.distinctOnly,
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
'@ -replace "`r`n", "`n"

  $returnIdx = $rawHome.LastIndexOf("  return (")
  if ($returnIdx -gt 0) {
    $rawHome = $rawHome.Insert($returnIdx, $helperBlock + "`n`n")
  }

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

  $footerMatch = [regex]::Match($rawHome, '<footer\b')
  if ($footerMatch.Success) {
    $rawHome = $rawHome.Insert($footerMatch.Index, $cardBlock + "`n        ")
  }
}

[System.IO.File]::WriteAllText($homePath, $rawHome.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Evaluation orchestrateur et persistance Hall of Fame branches dans src/app/page.tsx." -ForegroundColor Green

# 2. Enrichir src/app/hall-of-fame/page.tsx avec un composant d'affichage du classement 100 pts et des justifications
$hofPath = $pages["hall-of-fame"]
if (Test-Path $hofPath) {
  $rawHof = ([System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  if (-not $rawHof.Contains("function HallOfFameScoringBoard")) {
    $hofBoard = @'

export function HallOfFameScoringBoard(props: {
  models: HofModelRow[];
  recentDetails?: DebateScoreDetailRow[];
}) {
  const { models, recentDetails = [] } = props;
  return (
    <section className="mx-auto mt-8 w-full max-w-6xl space-y-6 text-slate-100">
      <div className="overflow-x-auto rounded-2xl border border-slate-800 bg-slate-900/80">
        <table className="w-full text-left text-sm">
          <thead className="border-b border-slate-800 bg-slate-950/70 text-xs uppercase text-slate-400">
            <tr>
              <th className="px-4 py-3">#</th>
              <th className="px-4 py-3">LLM</th>
              <th className="px-4 py-3">Points (100 pts / session)</th>
              <th className="px-4 py-3">Moy. / manche</th>
              <th className="px-4 py-3">Victoires</th>
              <th className="px-4 py-3">Sessions</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-800/80">
            {models.map((row, index) => (
              <tr key={row.model_id} className="hover:bg-slate-800/30">
                <td className="px-4 py-3 font-mono text-xs text-slate-400">{index + 1}</td>
                <td className="px-4 py-3 font-mono text-xs font-semibold text-slate-100">{row.model_id}</td>
                <td className="px-4 py-3 font-bold text-indigo-300">{Number(row.total_points).toFixed(2)}</td>
                <td className="px-4 py-3 text-slate-200">{Number(row.avg_points_per_round).toFixed(2)}</td>
                <td className="px-4 py-3 text-emerald-300">{row.wins_count}</td>
                <td className="px-4 py-3 text-slate-300">{row.rounds_scored}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {recentDetails.length > 0 && (
        <div className="grid gap-3 md:grid-cols-2">
          {recentDetails.map((d) => (
            <div key={d.id} className="rounded-xl border border-slate-800 bg-slate-900/70 p-4">
              <div className="flex items-center justify-between gap-2">
                <span className="font-mono text-xs font-semibold text-slate-100">{d.model_id}</span>
                <span className="text-xs font-semibold text-indigo-300">
                  {Number(d.points_awarded).toFixed(2)} pts ({Number(d.persuasion_share).toFixed(1)}%)
                </span>
              </div>
              {d.rationale && <p className="mt-2 text-xs text-slate-300">{d.rationale}</p>}
            </div>
          ))}
        </div>
      )}
    </section>
  );
}
'@ -replace "`r`n", "`n"

    $idxExport = $rawHof.LastIndexOf("export default function")
    if ($idxExport -gt 0) {
      $rawHof = $rawHof.Insert($idxExport, $hofBoard + "`n`n")
    }
    [System.IO.File]::WriteAllText($hofPath, $rawHof.TrimEnd() + "`n", $utf8NoBom)
    Write-Host "OK - HallOfFameScoringBoard ajoute dans hall-of-fame/page.tsx." -ForegroundColor Green
  }
}

# 3. Horodatages en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green