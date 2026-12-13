$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. S'assurer que "use client"; est en ligne 1
$raw = [regex]::Replace($raw, '(?m)^"use client";\s*\r?\n', '')
$raw = '"use client";' + "`n`n" + $raw.TrimStart() + "`n"

# 2. Ajouter ou remplacer ARENA_COMBO_OPTIONS_BY_LANG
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

if ($raw -match '(?ms)const ARENA_COMBO_OPTIONS_BY_LANG[\s\S]*?\n\};\n') {
  $raw = [regex]::Replace($raw, '(?ms)const ARENA_COMBO_OPTIONS_BY_LANG[\s\S]*?\n\};\n', $comboDict + "`n")
} else {
  $anchorConst = "const EXTRA_LABELS"
  $idxConst = $raw.IndexOf($anchorConst)
  if ($idxConst -ge 0) {
    $endObj = $raw.IndexOf("`n};", $idxConst)
    if ($endObj -ge 0) {
      $raw = $raw.Insert($endObj + 3, "`n`n" + $comboDict)
    }
  }
}

# 3. Câbler les libellés dynamiques dans le JSX s'ils sont présents
$raw = $raw.Replace('>LLMs distincts<', '>{ARENA_COMBO_OPTIONS_BY_LANG[uiLang].distinctLlmsLabel}<')
$raw = $raw.Replace('>Unterschiedliche LLMs<', '>{ARENA_COMBO_OPTIONS_BY_LANG[uiLang].distinctLlmsLabel}<')
$raw = $raw.Replace('>Distinct LLMs<', '>{ARENA_COMBO_OPTIONS_BY_LANG[uiLang].distinctLlmsLabel}<')

# 4. Ajouter le useEffect de declenchement automatique juste avant // === SCORING_MODULE_END ===
$autoEffectSnippet = @'
  useEffect(() => {
    if (typeof window !== "undefined") {
      (window as unknown as Record<string, unknown>).__triggerScoringTest = () => {
        scoredSessionRef.current = "";
        const fallbackModels = ["meta/muse-ember-1.1:free", "liquid/lfm-3-1.7b:free"];
        const fallbackSynth = typeof summary === "string" && summary.trim()
          ? summary.trim()
          : document.body.innerText.slice(-1200);
        void finalizeDebatePersuasionScoring({
          sessionKey: `manual-test::${Date.now()}`,
          topicText: typeof topic === "string" && topic.trim() ? topic.trim() : "Session",
          synthesisText: fallbackSynth,
          participantIds: fallbackModels,
          orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
          modeValue: "debate",
          distinctOnly: true,
        });
      };
    }

    const isBusy =
      (typeof running === "boolean" && running) ||
      (typeof isRunning === "boolean" && isRunning) ||
      (typeof loading === "boolean" && loading);
    if (isBusy) return;

    const synthCandidate =
      (typeof summary === "string" && summary.trim())
        ? summary.trim()
        : (typeof consensusSummary === "string" && consensusSummary.trim())
          ? consensusSummary.trim()
          : "";
    if (!synthCandidate) return;

    const modelIds: string[] = [];
    if (Array.isArray(participants)) {
      for (const p of participants) {
        if (p && typeof p === "object") {
          const m = (p as Record<string, unknown>).modelUsed ?? (p as Record<string, unknown>).model_id ?? (p as Record<string, unknown>).model;
          if (typeof m === "string" && m.trim() && !modelIds.includes(m.trim())) {
            modelIds.push(m.trim());
          }
        }
      }
    }
    if (modelIds.length === 0 && Array.isArray(selectedModels)) {
      for (const m of selectedModels) {
        if (typeof m === "string" && m.trim() && !modelIds.includes(m.trim())) {
          modelIds.push(m.trim());
        }
      }
    }
    if (modelIds.length === 0) return;

    const topicText = typeof topic === "string" && topic.trim() ? topic.trim() : "Session";
    const sessionKey = `${topicText.slice(0, 80)}::${synthCandidate.length}::${modelIds.join(",")}`;
    void finalizeDebatePersuasionScoring({
      sessionKey,
      topicText,
      synthesisText: synthCandidate,
      participantIds: modelIds,
      orchestratorId: typeof orchestratorModel === "string" && orchestratorModel.trim() ? orchestratorModel.trim() : "auto",
      modeValue: "debate",
      distinctOnly: true,
    });
  });

  // === SCORING_MODULE_END ===
'@ -replace "`r`n", "`n"

if ($raw -match '// === SCORING_MODULE_END ===') {
  $raw = [regex]::Replace(
    $raw,
    '(?ms)useEffect\(\(\) => \{[\s\S]*?// === SCORING_MODULE_END ===',
    $autoEffectSnippet
  )
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - Combos multilingues et declenchement automatique de scoring cables dans src/app/page.tsx." -ForegroundColor Green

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