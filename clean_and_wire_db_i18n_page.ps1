$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$homePath = Join-Path $projectRoot "src\app\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $homePath)) {
  throw "Fichier introuvable : $homePath"
}

$raw = ([System.IO.File]::ReadAllText($homePath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# 1. "use client"; en ligne 1
$raw = [regex]::Replace($raw, '(?m)^"use client";\s*\r?\n', '')
$raw = '"use client";' + "`n`n" + $raw.TrimStart() + "`n"

# 2. Importer ArenaHeader et useDbTranslations depuis @/lib/i18n-db
if ($raw -notmatch 'from\s+"@/components/ArenaHeader"') {
  $raw = $raw.Replace(
    'import { ArenaBackdrop } from "@/components/ArenaBackdrop";',
    'import { ArenaBackdrop } from "@/components/ArenaBackdrop";' + "`n" + 'import { ArenaHeader } from "@/components/ArenaHeader";'
  )
}
if ($raw -notmatch 'from\s+"@/lib/i18n-db"') {
  $raw = $raw.Replace(
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";',
    'import { UI_TEXT, type UiLang } from "@/lib/i18n";' + "`n" + 'import { useDbTranslations } from "@/lib/i18n-db";'
  )
}

# 3. Retirer les dictionnaires en dur SURPRISE_TOPICS_BY_LANG, EXTRA_LABELS et ARENA_COMBO_OPTIONS_BY_LANG
$raw = [regex]::Replace($raw, '(?ms)^const SURPRISE_TOPICS_BY_LANG[\s\S]*?\n\};\n\n?', '')
$raw = [regex]::Replace($raw, '(?ms)^const EXTRA_LABELS[\s\S]*?\n\};\n\n?', '')
$raw = [regex]::Replace($raw, '(?ms)^const ARENA_COMBO_OPTIONS_BY_LANG[\s\S]*?\n\};\n\n?', '')

# 4. Brancher useDbTranslations juste apres const [uiLang, ...]
if ($raw -notmatch '\buseDbTranslations\(') {
  $raw = [regex]::Replace(
    $raw,
    '(const \[uiLang, setUiLang\] = useState<UiLang>\("fr"\);[^\r\n]*\n)',
    '$1  const { availableLangs: dbLangs, tr: trDb } = useDbTranslations(uiLang);' + "`n" + '  const tDb = (key: string, fallback: string): string => { const v = trDb(key); return v && v.trim().length > 0 ? v : fallback; };' + "`n"
  )
}

# 5. Remplacer le select de langue codé en dur par les langues dynamiques de la BDD (dbLangs)
$dynamicLangSelect = @'
    <div className="flex items-center gap-2">
      <label htmlFor="uiLangSelect" className="text-xs text-slate-400">
        {tDb("nav.language", t.uiLangLabel)}
      </label>
      <select
        id="uiLangSelect"
        value={uiLang}
        onChange={(e) => handleLangChange(e.target.value as UiLang)}
        className="rounded-lg bg-slate-900/90 border border-slate-700 px-2.5 py-1.5 text-xs text-slate-100"
      >
        {dbLangs.length > 0 ? (
          dbLangs.map((item) => (
            <option key={item.code} value={item.code}>
              {item.label}
            </option>
          ))
        ) : (
          <>
            <option value="fr">FR</option>
            <option value="en">EN</option>
          </>
        )}
      </select>
    </div>
'@ -replace "`r`n", "`n"

$raw = [regex]::Replace(
  $raw,
  '(?ms)\s*<div className="flex items-center gap-2">\s*<label htmlFor="uiLangSelect"[\s\S]*?</select>\s*</div>',
  "`n" + $dynamicLangSelect
)

# 6. Remplacer les references lx.* et ARENA_COMBO_OPTIONS_BY_LANG.* par tDb(...)
$raw = $raw.Replace('{lx.surpriseBtn}', '{tDb("arena.surprise_me", "Surprends-moi !")}')
$raw = $raw.Replace('{lx.autoClassTitle}', '{tDb("arena.auto_classification_title", "Classification automatique par l''orchestrateur :")}')
$raw = $raw.Replace('{lx.autoClassHint}', '{tDb("arena.auto_classification_hint", "Déterminée à partir de votre sujet au lancement")}')
$raw = $raw.Replace('{lx.taxonomyRefLabel}', '{tDb("arena.taxonomy_ref", "Référentiel")}')
$raw = $raw.Replace('{lx.orchestratorLabel}', '{tDb("arena.orchestrator_label", "Orchestrateur")}')
$raw = $raw.Replace('{lx.orchModeAuto}', '{tDb("arena.orch_mode_auto", "Automatique (dynamique)")}')
$raw = $raw.Replace('{lx.orchModeManual}', '{tDb("arena.orch_mode_manual", "Choix manuel du LLM orchestrateur")}')
$raw = $raw.Replace('{lx.orchModelLabel}', '{tDb("arena.orch_model_label", "Modèle orchestrateur")}')
$raw = $raw.Replace('{lx.refreshModelsBtn}', '{tDb("arena.refresh_models", "Actualiser modèles")}')
$raw = $raw.Replace('{lx.refreshingModelsBtn}', '{tDb("arena.refreshing_models", "Actualisation...")}')
$raw = $raw.Replace('{lx.engineNoticeTitle}', '{tDb("arena.engine_notice_title", "Notification moteur / quota")}')
$raw = $raw.Replace('{lx.persuasionTitle}', '{tDb("arena.persuasion_title", "Évaluation de force de persuasion")}')
$raw = $raw.Replace('{lx.bestPersuasion}', '{tDb("arena.best_persuasion", "Meilleure force de persuasion")}')
$raw = $raw.Replace('{lx.persuasionScoreLabel}', '{tDb("arena.persuasion_score", "Force de persuasion")}')
$raw = $raw.Replace('{lx.winnerBadge}', '{tDb("arena.winner_badge", "Vainqueur")}')
$raw = $raw.Replace('${lx.scoringProgress}', '${tDb("arena.scoring_progress", "& notation...")}')
$raw = $raw.Replace('setProgressLabel(lx.classifyingProgress);', 'setProgressLabel(tDb("arena.classifying_progress", "Classification par l''orchestrateur..."));')
$raw = $raw.Replace('setProgressLabel(lx.framingProgress);', 'setProgressLabel(tDb("arena.framing_progress", "1 — Cadrage..."));')

$raw = [regex]::Replace($raw, 'ARENA_COMBO_OPTIONS_BY_LANG\[uiLang\]\.distinctLlmsHint', 'tDb("arena.distinct_llms_hint", "Exiger des modèles différents lorsque c''est possible")')
$raw = [regex]::Replace($raw, 'ARENA_COMBO_OPTIONS_BY_LANG\[uiLang\]\.distinctLlmsLabel', 'tDb("arena.distinct_llms_label", "LLMs distincts")')
$raw = [regex]::Replace($raw, 'ARENA_COMBO_OPTIONS_BY_LANG\[uiLang\]\.modeDebateLabel', 'tDb("arena.mode_debate_label", t.modeDebate)')
$raw = [regex]::Replace($raw, 'ARENA_COMBO_OPTIONS_BY_LANG\[uiLang\]\.modeDialogueLabel', 'tDb("arena.mode_dialogue_label", t.modeDialogue)')
$raw = [regex]::Replace($raw, 'ARENA_COMBO_OPTIONS_BY_LANG\[uiLang\]\.selectionAutoLabel', 'tDb("arena.selection_auto_label", t.modelModeAuto)')
$raw = [regex]::Replace($raw, 'ARENA_COMBO_OPTIONS_BY_LANG\[uiLang\]\.selectionManualLabel', 'tDb("arena.selection_manual_label", t.modelModeManual)')

# 7. Ajouter autoComplete="current-password" sur le champ mot de passe
$raw = [regex]::Replace(
  $raw,
  '<input\s+type="password"([^>]*?)(?<!autoComplete="[^"]*")\s*/>',
  '<input type="password"$1 autoComplete="current-password" />'
)

# 8. Remplacer l'ancien <header> en dur de l'arene par <ArenaHeader />
$headerStart = $raw.IndexOf('<header className="flex flex-wrap items-center justify-between')
if ($headerStart -ge 0) {
  $headerEndTag = '</header>'
  $headerEndIdx = $raw.IndexOf($headerEndTag, $headerStart)
  if ($headerEndIdx -ge 0) {
    $fullHeaderEnd = $headerEndIdx + $headerEndTag.Length
    $replacementHeader = @'
        <ArenaHeader
          lang={uiLang}
          onLangChange={(next) => handleLangChange(next as UiLang)}
        />
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="rounded-lg border border-slate-800 bg-slate-900/90 backdrop-blur-sm px-3 py-1.5 text-xs text-slate-300">
            {tDb("arena.tokens_remaining", t.tokensRemainingLabel)}:{" "}
            <strong className="text-emerald-400">
              {tokensRemaining.toLocaleString()}
            </strong>{" "}
            <span className="text-slate-500">
              ({tokensUsed.toLocaleString()} {tDb("arena.tokens_used", t.tokensUsedLabel).toLowerCase()})
            </span>
          </div>
          {scoringStatus && (
            <span className="rounded-lg border border-indigo-700/50 bg-indigo-950/40 px-3 py-1.5 text-xs text-indigo-200">
              {tDb("arena.scoring_status", "Scoring")} : {scoringStatus}
            </span>
          )}
        </div>
'@ -replace "`r`n", "`n"
    $raw = $raw.Remove($headerStart, $fullHeaderEnd - $headerStart).Insert($headerStart, $replacementHeader)
  }
}

[System.IO.File]::WriteAllText($homePath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - src/app/page.tsx nettoye et recable sur useDbTranslations + ArenaHeader." -ForegroundColor Green

# 9. Mettre a jour src/lib/page-timestamps.ts en UTF-8 sans BOM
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