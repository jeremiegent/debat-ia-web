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

function Convert-ToSlugKey([string]$prefix, [string]$rawText) {
  $clean = $rawText.Trim()
  if ($clean.Length -gt 48) { $clean = $clean.Substring(0, 48) }
  $ascii = [System.Text.Encoding]::ASCII.GetString(
    [System.Text.Encoding]::Convert(
      [System.Text.Encoding]::UTF8,
      [System.Text.Encoding]::GetEncoding([System.Text.Encoding]::ASCII.EncodingName, (New-Object System.Text.EncoderReplacementFallback("")), (New-Object System.Text.DecoderExceptionFallback)),
      [System.Text.Encoding]::UTF8.GetBytes($clean)
    )
  )
  $slug = [regex]::Replace($ascii.ToLowerInvariant(), '[^a-z0-9]+', '_').Trim('_')
  if ([string]::IsNullOrWhiteSpace($slug)) { $slug = "label" }
  return ($prefix + "." + $slug)
}

function Escape-SqlLiteral([string]$s) {
  return "'" + ($s -replace "'", "''") + "'"
}

# 1. Creer src/lib/i18n-db.ts : 100% pilotage par public.ui_translations, langues dynamiques, zero fallback en dur
$i18nPath = Join-Path $projectRoot "src\lib\i18n-db.ts"
$i18nDir = Split-Path -Parent $i18nPath
if (-not (Test-Path $i18nDir)) { New-Item -ItemType Directory -Path $i18nDir -Force | Out-Null }

$i18nLines = @(
  '"use client";',
  '',
  'import { useEffect, useState } from "react";',
  'import { createClient } from "@/lib/supabase/client";',
  '',
  'export interface LangOption {',
  '  code: string;',
  '  label: string;',
  '}',
  '',
  'interface AllTranslationsSnapshot {',
  '  byLang: Record<string, Record<string, string>>;',
  '  langs: LangOption[];',
  '}',
  '',
  'let snapshotCache: AllTranslationsSnapshot | null = null;',
  '',
  'function buildSnapshot(rows: Array<{ lang?: unknown; translation_key?: unknown; translation_value?: unknown }>): AllTranslationsSnapshot {',
  '  const byLang: Record<string, Record<string, string>> = {};',
  '  const langCodesSet = new Set<string>();',
  '',
  '  for (const row of rows) {',
  '    if (!row) continue;',
  '    const code = typeof row.lang === "string" ? row.lang.trim() : "";',
  '    const key = typeof row.translation_key === "string" ? row.translation_key.trim() : "";',
  '    const val = typeof row.translation_value === "string" ? row.translation_value : "";',
  '    if (!code || !key) continue;',
  '    langCodesSet.add(code);',
  '    if (!byLang[code]) byLang[code] = {};',
  '    if (val.trim().length > 0) {',
  '      byLang[code][key] = val;',
  '    }',
  '  }',
  '',
  '  const langs: LangOption[] = Array.from(langCodesSet).map((code) => {',
  '    const customLabel =',
  '      byLang[code]?.[`lang.label.${code}`] ||',
  '      byLang["fr"]?.[`lang.label.${code}`] ||',
  '      byLang["en"]?.[`lang.label.${code}`];',
  '    const label =',
  '      typeof customLabel === "string" && customLabel.trim().length > 0',
  '        ? customLabel.trim()',
  '        : code.toUpperCase();',
  '    return { code, label };',
  '  });',
  '',
  '  return { byLang, langs };',
  '}',
  '',
  'export function useDbTranslations(lang?: string | null) {',
  '  const [snapshot, setSnapshot] = useState<AllTranslationsSnapshot | null>(() => snapshotCache);',
  '  const [loaded, setLoaded] = useState<boolean>(() => Boolean(snapshotCache));',
  '',
  '  useEffect(() => {',
  '    let active = true;',
  '    const supabase = createClient();',
  '    supabase',
  '      .from("ui_translations")',
  '      .select("lang, translation_key, translation_value")',
  '      .then(({ data, error }) => {',
  '        if (!active || error || !Array.isArray(data)) return;',
  '        const built = buildSnapshot(data);',
  '        snapshotCache = built;',
  '        setSnapshot(built);',
  '        setLoaded(true);',
  '      });',
  '    return () => {',
  '      active = false;',
  '    };',
  '  }, []);',
  '',
  '  const availableLangs: LangOption[] = snapshot?.langs ?? [];',
  '  const activeLang =',
  '    typeof lang === "string" && lang.trim().length > 0',
  '      ? lang.trim()',
  '      : availableLangs[0]?.code ?? "";',
  '  const map: Record<string, string> = (activeLang && snapshot?.byLang[activeLang]) ? snapshot.byLang[activeLang] : {};',
  '',
  '  function tr(key: string): string {',
  '    const val = map[key];',
  '    return typeof val === "string" ? val : "";',
  '  }',
  '',
  '  return { lang: activeLang, availableLangs, translations: map, tr, loaded };',
  '}'
)
[System.IO.File]::WriteAllText($i18nPath, ($i18nLines -join "`n") + "`n", $utf8NoBom)

# 2. ArenaHeader : 100% pilotage par public.ui_translations et langues dynamiques
$headerPath = Join-Path $projectRoot "src\components\ArenaHeader.tsx"
$headerLines = @(
  '"use client";',
  '',
  'import React, { useEffect, useRef, useState } from "react";',
  'import Link from "next/link";',
  'import { usePathname, useRouter } from "next/navigation";',
  'import { createClient } from "@/lib/supabase/client";',
  'import { useDbTranslations } from "@/lib/i18n-db";',
  '',
  'export function ArenaHeader({',
  '  lang,',
  '  onLangChange,',
  '}: {',
  '  lang?: string;',
  '  onLangChange?: (nextLang: string) => void;',
  '}) {',
  '  const pathname = usePathname();',
  '  const router = useRouter();',
  '  const [selectedLang, setSelectedLang] = useState<string>(typeof lang === "string" ? lang : "");',
  '  const [userEmail, setUserEmail] = useState<string | null>(null);',
  '  const [signingOut, setSigningOut] = useState(false);',
  '  const [docsOpen, setDocsOpen] = useState(false);',
  '  const closeTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);',
  '',
  '  const { lang: effectiveLang, availableLangs, tr } = useDbTranslations(selectedLang || lang);',
  '',
  '  useEffect(() => {',
  '    if (typeof lang === "string" && lang.trim().length > 0) {',
  '      setSelectedLang(lang.trim());',
  '      return;',
  '    }',
  '    if (typeof window !== "undefined") {',
  '      const stored = window.localStorage.getItem("debat_ui_lang");',
  '      if (stored && stored.trim().length > 0) {',
  '        setSelectedLang(stored.trim());',
  '      }',
  '    }',
  '  }, [lang]);',
  '',
  '  useEffect(() => {',
  '    if (!selectedLang && availableLangs.length > 0) {',
  '      setSelectedLang(availableLangs[0].code);',
  '    }',
  '  }, [selectedLang, availableLangs]);',
  '',
  '  function openDocsMenu() {',
  '    if (closeTimerRef.current) {',
  '      clearTimeout(closeTimerRef.current);',
  '      closeTimerRef.current = null;',
  '    }',
  '    setDocsOpen(true);',
  '  }',
  '',
  '  function scheduleCloseDocsMenu() {',
  '    if (closeTimerRef.current) {',
  '      clearTimeout(closeTimerRef.current);',
  '    }',
  '    closeTimerRef.current = setTimeout(() => {',
  '      setDocsOpen(false);',
  '    }, 180);',
  '  }',
  '',
  '  useEffect(() => {',
  '    return () => {',
  '      if (closeTimerRef.current) clearTimeout(closeTimerRef.current);',
  '    };',
  '  }, []);',
  '',
  '  useEffect(() => {',
  '    let active = true;',
  '    const supabase = createClient();',
  '    supabase.auth.getUser().then(({ data }) => {',
  '      if (!active) return;',
  '      setUserEmail(data?.user?.email ?? null);',
  '    });',
  '    const { data: authSub } = supabase.auth.onAuthStateChange((_event, session) => {',
  '      if (!active) return;',
  '      setUserEmail(session?.user?.email ?? null);',
  '    });',
  '    return () => {',
  '      active = false;',
  '      authSub?.subscription?.unsubscribe();',
  '    };',
  '  }, []);',
  '',
  '  function handleSelectLang(next: string) {',
  '    setSelectedLang(next);',
  '    if (typeof window !== "undefined") {',
  '      window.localStorage.setItem("debat_ui_lang", next);',
  '    }',
  '    if (onLangChange) {',
  '      onLangChange(next);',
  '    }',
  '  }',
  '',
  '  async function handleLogout() {',
  '    if (signingOut) return;',
  '    setSigningOut(true);',
  '    try {',
  '      const supabase = createClient();',
  '      await supabase.auth.signOut();',
  '      router.push("/");',
  '      router.refresh();',
  '    } finally {',
  '      setSigningOut(false);',
  '    }',
  '  }',
  '',
  '  const arenaActive = pathname === "/";',
  '  const hofActive = pathname?.startsWith("/hall-of-fame");',
  '  const docsActive = pathname?.startsWith("/documentation") || pathname?.startsWith("/guide-cles");',
  '  const profileActive = pathname?.startsWith("/profil");',
  '',
  '  return (',
  '    <header className="relative z-20 mx-auto mb-6 flex w-full max-w-6xl flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-800/80 bg-slate-900/85 px-4 py-3 backdrop-blur-md">',
  '      <nav aria-label="Primary" className="flex flex-wrap items-center gap-1.5">',
  '        <Link',
  '          href="/"',
  '          className={',
  '            arenaActive',
  '              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"',
  '          }',
  '        >',
  '          {tr("nav.arena")}',
  '        </Link>',
  '',
  '        <Link',
  '          href="/hall-of-fame"',
  '          className={',
  '            hofActive',
  '              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"',
  '          }',
  '        >',
  '          {tr("nav.hall_of_fame")}',
  '        </Link>',
  '',
  '        <div',
  '          className="relative"',
  '          onMouseEnter={openDocsMenu}',
  '          onMouseLeave={scheduleCloseDocsMenu}',
  '        >',
  '          <div className="flex items-center">',
  '            <Link',
  '              href="/documentation"',
  '              onClick={() => setDocsOpen(false)}',
  '              className={',
  '                docsActive',
  '                  ? "rounded-l-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '                  : "rounded-l-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"',
  '              }',
  '            >',
  '              {tr("nav.documentation")}',
  '            </Link>',
  '            <button',
  '              type="button"',
  '              aria-expanded={docsOpen}',
  '              onClick={() => setDocsOpen((prev) => !prev)}',
  '              className={',
  '                docsActive',
  '                  ? "rounded-r-lg border-y border-r border-indigo-500/50 bg-indigo-500/20 px-2 py-1.5 text-xs text-white"',
  '                  : "rounded-r-lg px-2 py-1.5 text-xs text-slate-300 hover:bg-slate-800/80 hover:text-white"',
  '              }',
  '            >',
  '              {tr("nav.submenu_toggle")}',
  '            </button>',
  '          </div>',
  '',
  '          {docsOpen && (',
  '            <div',
  '              onMouseEnter={openDocsMenu}',
  '              onMouseLeave={scheduleCloseDocsMenu}',
  '              className="absolute left-0 top-full z-30 pt-1.5"',
  '            >',
  '              <div className="min-w-48 rounded-xl border border-slate-700/80 bg-slate-900/95 p-1.5 shadow-2xl backdrop-blur-md">',
  '                <Link',
  '                  href="/documentation"',
  '                  onClick={() => setDocsOpen(false)}',
  '                  className="block rounded-lg px-3 py-2 text-xs font-medium text-slate-100 hover:bg-slate-800"',
  '                >',
  '                  {tr("nav.documentation")}',
  '                </Link>',
  '                <Link',
  '                  href="/guide-cles"',
  '                  onClick={() => setDocsOpen(false)}',
  '                  className="block rounded-lg px-3 py-2 text-xs font-medium text-indigo-200 hover:bg-slate-800"',
  '                >',
  '                  {tr("nav.keys_guide")}',
  '                </Link>',
  '              </div>',
  '            </div>',
  '          )}',
  '        </div>',
  '',
  '        <Link',
  '          href="/profil"',
  '          className={',
  '            profileActive',
  '              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-200 hover:bg-slate-800/80 hover:text-white"',
  '          }',
  '        >',
  '          {tr("nav.profile")}',
  '        </Link>',
  '      </nav>',
  '',
  '      <div className="flex flex-wrap items-center gap-2.5">',
  '        <label htmlFor="sharedUiLangSelect" className="sr-only">',
  '          {tr("nav.language")}',
  '        </label>',
  '        <select',
  '          id="sharedUiLangSelect"',
  '          value={effectiveLang}',
  '          onChange={(e) => handleSelectLang(e.target.value)}',
  '          className="rounded-lg border border-slate-700 bg-slate-950/90 px-2.5 py-1.5 text-xs text-slate-100 focus:border-indigo-500 focus:outline-none"',
  '        >',
  '          {availableLangs.map((item) => (',
  '            <option key={item.code} value={item.code}>',
  '              {item.label}',
  '            </option>',
  '          ))}',
  '        </select>',
  '',
  '        {userEmail && (',
  '          <span className="max-w-48 truncate rounded-lg border border-slate-800 bg-slate-950/80 px-2.5 py-1.5 text-xs text-slate-200" title={userEmail}>',
  '            {userEmail}',
  '          </span>',
  '        )}',
  '',
  '        <button',
  '          type="button"',
  '          onClick={handleLogout}',
  '          disabled={signingOut}',
  '          className="rounded-lg border border-rose-500/40 bg-rose-950/30 px-3 py-1.5 text-xs font-medium text-rose-200 hover:bg-rose-900/40 disabled:opacity-50"',
  '        >',
  '          {tr("nav.logout")}',
  '        </button>',
  '      </div>',
  '    </header>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($headerPath, ($headerLines -join "`n") + "`n", $utf8NoBom)

# 3. PageFooter : 100% pilotage par public.ui_translations (sans fallback en dur)
$footerPath = Join-Path $projectRoot "src\components\PageFooter.tsx"
$footerLines = @(
  '"use client";',
  '',
  'import React from "react";',
  'import { useDbTranslations } from "@/lib/i18n-db";',
  'import { PAGE_LAST_UPDATED_DE, type PageTimestampKey } from "@/lib/page-timestamps";',
  '',
  'export function PageFooter({',
  '  pageKey,',
  '  lang,',
  '}: {',
  '  pageKey: PageTimestampKey;',
  '  lang?: string;',
  '}) {',
  '  const { tr } = useDbTranslations(lang);',
  '  const stamp = PAGE_LAST_UPDATED_DE[pageKey];',
  '  if (!stamp) return null;',
  '',
  '  return (',
  '    <footer className="relative z-10 mx-auto mt-10 w-full max-w-6xl border-t border-slate-800/70 pt-4 pb-6 text-center text-[11px] text-slate-400">',
  '      <span>{tr("footer.last_updated")} </span>',
  '      <span className="font-mono text-slate-300">{stamp}</span>',
  '    </footer>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($footerPath, ($footerLines -join "`n") + "`n", $utf8NoBom)

# 4. Retirer tout fallback en dur dans les appels trDb("key", "fallback") et collecter les cles dans supabase/seed_ui_translations.sql
$sqlEntries = New-Object System.Collections.Generic.List[string]
$seenSqlKeys = @{}
$hasLetterPattern = '[A-Za-z\u00C0-\u024F]'

# Ajouter les cles de navigation et footer en FR et EN
$baseSeeds = @(
  @("fr", "nav.arena", "Arene"),
  @("en", "nav.arena", "Arena"),
  @("fr", "nav.hall_of_fame", "Hall of Fame"),
  @("en", "nav.hall_of_fame", "Hall of Fame"),
  @("fr", "nav.documentation", "Documentation"),
  @("en", "nav.documentation", "Documentation"),
  @("fr", "nav.keys_guide", "Guide des cles"),
  @("en", "nav.keys_guide", "API Keys Guide"),
  @("fr", "nav.profile", "Profil"),
  @("en", "nav.profile", "Profile"),
  @("fr", "nav.logout", "Deconnexion"),
  @("en", "nav.logout", "Sign out"),
  @("fr", "nav.language", "Langue"),
  @("en", "nav.language", "Language"),
  @("fr", "nav.submenu_toggle", "v"),
  @("en", "nav.submenu_toggle", "v"),
  @("fr", "footer.last_updated", "Derniere modification de cette page :"),
  @("en", "footer.last_updated", "Last updated (Germany time):"),
  @("fr", "lang.label.fr", "Francais"),
  @("en", "lang.label.fr", "French"),
  @("fr", "lang.label.en", "English"),
  @("en", "lang.label.en", "English")
)

foreach ($b in $baseSeeds) {
  $id = $b[0] + "|" + $b[1]
  if (-not $seenSqlKeys.ContainsKey($id)) {
    $seenSqlKeys[$id] = $true
    $sqlEntries.Add(('({0}, {1}, {2})' -f (Escape-SqlLiteral $b[0]), (Escape-SqlLiteral $b[1]), (Escape-SqlLiteral $b[2])))
  }
}

foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $langVar = if ($pKey -eq "hall-of-fame") { "lang" } else { "uiLang" }
  $hookCall = ('  const { tr: trDb, availableLangs: dbLangs } = useDbTranslations(__LANG__);' -replace '__LANG__', $langVar)

  $cleaned = New-Object System.Collections.Generic.List[string]
  foreach ($ln in $lines) {
    $cur = $ln
    if ($cur.Trim().StartsWith("const { tr: trDb")) {
      $cleaned.Add($hookCall)
      continue
    }

    # Transformer les textes JSX directs restants en trDb("key") sans fallback
    $matches = [regex]::Matches($cur, '>([^<>{}\r\n]{2,140})<')
    for ($mIdx = $matches.Count - 1; $mIdx -ge 0; $mIdx--) {
      $m = $matches[$mIdx]
      $inner = $m.Groups[1].Value.Trim()
      if (($inner -match $hasLetterPattern) -and -not ($inner -match '^(?:https?://|/|0-9|\s*$)')) {
        $dbKey = Convert-ToSlugKey ($pKey -replace '-', '_') $inner
        $replacement = ('>{trDb("__KEY__")}<' -replace '__KEY__', $dbKey)
        $cur = $cur.Remove($m.Index, $m.Length).Insert($m.Index, $replacement)

        $sqlKeyId = "fr|" + $dbKey
        if (-not $seenSqlKeys.ContainsKey($sqlKeyId)) {
          $seenSqlKeys[$sqlKeyId] = $true
          $sqlEntries.Add(('({0}, {1}, {2})' -f (Escape-SqlLiteral "fr"), (Escape-SqlLiteral $dbKey), (Escape-SqlLiteral $inner)))
        }
      }
    }

    # Supprimer le 2e argument (fallback) de tout appel trDb("key", "fallback")
    $trCalls = [regex]::Matches($cur, 'trDb\(\s*"([^"]+)"\s*,\s*"((?:\\.|[^"\\])*)"\s*\)')
    for ($cIdx = $trCalls.Count - 1; $cIdx -ge 0; $cIdx--) {
      $cMatch = $trCalls[$cIdx]
      $kName = $cMatch.Groups[1].Value
      $fbRaw = $cMatch.Groups[2].Value -replace '\\"', '"' -replace '\\\\', '\'
      $sqlKeyId = "fr|" + $kName
      if (-not $seenSqlKeys.ContainsKey($sqlKeyId) -and $fbRaw.Trim().Length -gt 0) {
        $seenSqlKeys[$sqlKeyId] = $true
        $sqlEntries.Add(('({0}, {1}, {2})' -f (Escape-SqlLiteral "fr"), (Escape-SqlLiteral $kName), (Escape-SqlLiteral $fbRaw)))
      }
      $cleanCall = ('trDb("__K__")' -replace '__K__', $kName)
      $cur = $cur.Remove($cMatch.Index, $cMatch.Length).Insert($cMatch.Index, $cleanCall)
    }

    # Remplacer les <option value="fr">Francais</option> / <option value="en">English</option> en dur par les langues dynamiques de la base
    if ($cur -match '<option\s+value="(?:fr|en)"') {
      $cur = '            {dbLangs.map((l) => (<option key={l.code} value={l.code}>{l.label}</option>))}'
    }

    $cleaned.Add($cur)
  }

  [System.IO.File]::WriteAllText($pPath, (($cleaned.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey sans fallback en dur." -ForegroundColor Green
}

# 5. Ecrire supabase/seed_ui_translations.sql
$sqlDir = Join-Path $projectRoot "supabase"
if (-not (Test-Path $sqlDir)) { New-Item -ItemType Directory -Path $sqlDir -Force | Out-Null }
$sqlPath = Join-Path $sqlDir "seed_ui_translations.sql"

$sqlHeader = @(
  "-- Seed translations for public.ui_translations.",
  "insert into public.ui_translations (lang, translation_key, translation_value)",
  "values"
)
$sqlFooter = @(
  "on conflict (lang, translation_key) do update",
  "set translation_value = excluded.translation_value;"
)

if ($sqlEntries.Count -gt 0) {
  $sqlBody = ($sqlEntries.ToArray()) -join ",`n"
  [System.IO.File]::WriteAllText($sqlPath, (($sqlHeader + @($sqlBody) + $sqlFooter) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - Seed SQL ecrit dans $sqlPath ($($sqlEntries.Count) entrees)." -ForegroundColor Green
}

# 6. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green