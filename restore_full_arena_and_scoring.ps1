$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

Copy-Item -Path $homePath -Destination ($homePath + ".pre-restore.bak") -Force
$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. S'assurer que "use client"; est en premiere ligne
$raw = [regex]::Replace($raw, '(?m)^"use client";\s*\r?\n', '')
$raw = '"use client";' + "`n`n" + $raw.TrimStart() + "`n"

# 2. Ajouter les traductions et options dynamiques des combos de parametres de debat
if ($raw -notmatch 'ARENA_COMBO_OPTIONS_BY_LANG') {
  $comboDict = @'
const ARENA_COMBO_OPTIONS_BY_LANG: Record<
  UiLang,
  {
    distinctLlmsLabel: string;
    distinctLlmsHint: string;
    modeDebateLabel: string;
    modeDialogueLabel: string;
    selectionAutoLabel: string;
    selectionManualLabel: string;
    timeoutFastLabel: string;
    timeoutStandardLabel: string;
    timeoutExtendedLabel: string;
    connectedAsPrefix: string;
  }
> = {
  fr: {
    distinctLlmsLabel: "LLMs distincts",
    distinctLlmsHint: "Exiger des modèles différents lorsque c'est possible",
    modeDebateLabel: "Mode Débat (2 tours + synthèse)",
    modeDialogueLabel: "Mode Dialogue libre",
    selectionAutoLabel: "Sélection automatique",
    selectionManualLabel: "Sélection manuelle",
    timeoutFastLabel: "Rapide (20 s)",
    timeoutStandardLabel: "Standard (45 s)",
    timeoutExtendedLabel: "Étendu (90 s)",
    connectedAsPrefix: "Connecté :",
  },
  en: {
    distinctLlmsLabel: "Distinct LLMs",
    distinctLlmsHint: "Require distinct models whenever possible",
    modeDebateLabel: "Debate Mode (2 rounds + synthesis)",
    modeDialogueLabel: "Free Dialogue Mode",
    selectionAutoLabel: "Automatic selection",
    selectionManualLabel: "Manual selection",
    timeoutFastLabel: "Fast (20s)",
    timeoutStandardLabel: "Standard (45s)",
    timeoutExtendedLabel: "Extended (90s)",
    connectedAsPrefix: "Signed in:",
  },
  de: {
    distinctLlmsLabel: "Unterschiedliche LLMs",
    distinctLlmsHint: "Verschiedene Modelle bevorzugen, sofern möglich",
    modeDebateLabel: "Debattenmodus (2 Runden + Fazit)",
    modeDialogueLabel: "Freier Dialogmodus",
    selectionAutoLabel: "Automatische Auswahl",
    selectionManualLabel: "Manuelle Auswahl",
    timeoutFastLabel: "Schnell (20 Sek.)",
    timeoutStandardLabel: "Standard (45 Sek.)",
    timeoutExtendedLabel: "Erweitert (90 Sek.)",
    connectedAsPrefix: "Angemeldet:",
  },
  es: {
    distinctLlmsLabel: "LLMs distintos",
    distinctLlmsHint: "Exigir modelos distintos cuando sea posible",
    modeDebateLabel: "Modo Debate (2 rondas + síntesis)",
    modeDialogueLabel: "Modo Diálogo libre",
    selectionAutoLabel: "Selección automática",
    selectionManualLabel: "Selección manual",
    timeoutFastLabel: "Rápido (20 s)",
    timeoutStandardLabel: "Estándar (45 s)",
    timeoutExtendedLabel: "Extendido (90 s)",
    connectedAsPrefix: "Conectado:",
  },
};
'@ -replace "`r`n", "`n"

  $anchorConst = "const EXTRA_LABELS"
  $idxConst = $raw.IndexOf($anchorConst)
  if ($idxConst -ge 0) {
    $endObj = $raw.IndexOf("`n};", $idxConst)
    if ($endObj -ge 0) {
      $insertAt = $endObj + 3
      $raw = $raw.Insert($insertAt, "`n`n" + $comboDict)
    }
  }
}

# 3. Verifier que SCORING_MODULE est present et place juste apres les useState initiaux
if ($raw -notmatch '// === SCORING_MODULE_START ===') {
  $compMatch = [regex]::Match($raw, '(?m)^export\s+(?:default\s+)?function\s+[A-Za-z0-9_]+\s*\([^)]*\)\s*\{')
  if ($compMatch.Success) {
    $bodyStart = $compMatch.Index + $compMatch.Length
    $bodySub = $raw.Substring($bodyStart)
    $stateMatches = [regex]::Matches($bodySub, '(?m)^[ \t]*const\s+\[[^\]]+\]\s*=\s*useState[^\r\n]*')
    if ($stateMatches.Count -gt 0) {
      $lastState = $stateMatches[$stateMatches.Count - 1]
      $nlAfter = $bodySub.IndexOf("`n", $lastState.Index + $lastState.Length)
      $insertPos = if ($nlAfter -ge 0) { $bodyStart + $nlAfter + 1 } else { $bodyStart + $lastState.Index + $lastState.Length }
    } else {
      $insertPos = $bodyStart + 1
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
        // Repli normalise sur 100 points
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
  // === SCORING_MODULE_END ===
'@ -replace "`r`n", "`n"

    $raw = $raw.Insert($insertPos, "`n" + $scoringBlock + "`n")
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx mis a jour avec base multilingue et module de scoring securise." -ForegroundColor Green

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