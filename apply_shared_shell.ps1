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

# 1. Verifier / creer ArenaBackdrop.tsx si absent
$backdropPath = Join-Path $projectRoot "src\components\ArenaBackdrop.tsx"
if (-not (Test-Path $backdropPath)) {
  $bdDir = Split-Path -Parent $backdropPath
  if (-not (Test-Path $bdDir)) {
    New-Item -ItemType Directory -Path $bdDir -Force | Out-Null
  }
  $bdLines = @(
    '"use client";',
    '',
    'import React from "react";',
    '',
    'export function ArenaBackdrop() {',
    '  return (',
    '    <div className="pointer-events-none fixed inset-0 z-0 overflow-hidden">',
    '      <div',
    '        className="absolute inset-0 bg-cover bg-center bg-no-repeat opacity-25"',
    '        style={{ backgroundImage: "url(\x27/images/arena-bg.png\x27)" }}',
    '      />',
    '      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/85 via-slate-950/80 to-slate-950/95" />',
    '    </div>',
    '  );',
    '}'
  )
  [System.IO.File]::WriteAllText($backdropPath, ($bdLines -join "`n") + "`n", $utf8NoBom)
}

# 2. Creer ArenaHeader.tsx partage
$headerPath = Join-Path $projectRoot "src\components\ArenaHeader.tsx"
$headerDir = Split-Path -Parent $headerPath
if (-not (Test-Path $headerDir)) {
  New-Item -ItemType Directory -Path $headerDir -Force | Out-Null
}

$headerLines = @(
  '"use client";',
  '',
  'import React, { useEffect, useState } from "react";',
  'import Link from "next/link";',
  'import { usePathname, useRouter } from "next/navigation";',
  'import { createClient } from "@/lib/supabase/client";',
  '',
  'type HeaderLang = "fr" | "en";',
  '',
  'interface HeaderLabels {',
  '  brand: string;',
  '  arena: string;',
  '  hallOfFame: string;',
  '  docs: string;',
  '  profile: string;',
  '  logout: string;',
  '  langLabel: string;',
  '}',
  '',
  'const DEFAULT_LABELS: Record<HeaderLang, HeaderLabels> = {',
  '  fr: {',
  '    brand: "AI Arena",',
  '    arena: "Arene",',
  '    hallOfFame: "Hall of Fame",',
  '    docs: "Documentation",',
  '    profile: "Profil",',
  '    logout: "Deconnexion",',
  '    langLabel: "Langue",',
  '  },',
  '  en: {',
  '    brand: "AI Arena",',
  '    arena: "Arena",',
  '    hallOfFame: "Hall of Fame",',
  '    docs: "Documentation",',
  '    profile: "Profile",',
  '    logout: "Sign out",',
  '    langLabel: "Language",',
  '  },',
  '};',
  '',
  'const NAV_ITEMS = [',
  '  { href: "/", key: "arena" as const },',
  '  { href: "/hall-of-fame", key: "hallOfFame" as const },',
  '  { href: "/documentation", key: "docs" as const },',
  '  { href: "/profil", key: "profile" as const },',
  '];',
  '',
  'export function ArenaHeader({',
  '  lang,',
  '  onLangChange,',
  '}: {',
  '  lang?: string;',
  '  onLangChange?: (nextLang: HeaderLang) => void;',
  '}) {',
  '  const pathname = usePathname();',
  '  const router = useRouter();',
  '  const [currentLang, setCurrentLang] = useState<HeaderLang>(lang === "en" ? "en" : "fr");',
  '  const [dbOverrides, setDbOverrides] = useState<Partial<HeaderLabels>>({});',
  '  const [signingOut, setSigningOut] = useState(false);',
  '',
  '  useEffect(() => {',
  '    if (lang === "en" || lang === "fr") {',
  '      setCurrentLang(lang);',
  '      return;',
  '    }',
  '    if (typeof window !== "undefined") {',
  '      const stored = window.localStorage.getItem("debat_ui_lang");',
  '      if (stored === "en" || stored === "fr") {',
  '        setCurrentLang(stored);',
  '      }',
  '    }',
  '  }, [lang]);',
  '',
  '  useEffect(() => {',
  '    let active = true;',
  '    const supabase = createClient();',
  '    supabase',
  '      .from("ui_translations")',
  '      .select("translation_key, translation_value")',
  '      .eq("lang", currentLang)',
  '      .in("translation_key", [',
  '        "nav.arena",',
  '        "nav.hall_of_fame",',
  '        "nav.documentation",',
  '        "nav.profile",',
  '        "nav.logout",',
  '      ])',
  '      .then(({ data, error }) => {',
  '        if (!active || error || !Array.isArray(data)) return;',
  '        const next: Partial<HeaderLabels> = {};',
  '        for (const row of data) {',
  '          if (!row || typeof row.translation_value !== "string" || !row.translation_value.trim()) continue;',
  '          if (row.translation_key === "nav.arena") next.arena = row.translation_value;',
  '          if (row.translation_key === "nav.hall_of_fame") next.hallOfFame = row.translation_value;',
  '          if (row.translation_key === "nav.documentation") next.docs = row.translation_value;',
  '          if (row.translation_key === "nav.profile") next.profile = row.translation_value;',
  '          if (row.translation_key === "nav.logout") next.logout = row.translation_value;',
  '        }',
  '        setDbOverrides(next);',
  '      });',
  '    return () => {',
  '      active = false;',
  '    };',
  '  }, [currentLang]);',
  '',
  '  const base = DEFAULT_LABELS[currentLang];',
  '  const labels: HeaderLabels = {',
  '    ...base,',
  '    ...dbOverrides,',
  '  };',
  '',
  '  function handleSelectLang(next: HeaderLang) {',
  '    setCurrentLang(next);',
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
  '  return (',
  '    <header className="relative z-20 mx-auto mb-6 flex w-full max-w-6xl flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-800/80 bg-slate-900/75 px-4 py-3 backdrop-blur-md">',
  '      <div className="flex flex-wrap items-center gap-2 sm:gap-3">',
  '        <Link',
  '          href="/"',
  '          className="rounded-lg px-2.5 py-1 text-sm font-bold tracking-tight text-indigo-300 hover:bg-slate-800/70 hover:text-white"',
  '        >',
  '          {labels.brand}',
  '        </Link>',
  '        <nav aria-label="Primary" className="flex flex-wrap items-center gap-1.5">',
  '          {NAV_ITEMS.map((item) => {',
  '            const isActive = item.href === "/" ? pathname === "/" : pathname?.startsWith(item.href);',
  '            const text = labels[item.key];',
  '            return (',
  '              <Link',
  '                key={item.href}',
  '                href={item.href}',
  '                className={',
  '                  isActive',
  '                    ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '                    : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-300 hover:bg-slate-800/80 hover:text-white"',
  '                }',
  '              >',
  '                {text}',
  '              </Link>',
  '            );',
  '          })}',
  '        </nav>',
  '      </div>',
  '',
  '      <div className="flex items-center gap-2.5">',
  '        <label htmlFor="sharedUiLangSelect" className="sr-only">',
  '          {labels.langLabel}',
  '        </label>',
  '        <select',
  '          id="sharedUiLangSelect"',
  '          value={currentLang}',
  '          onChange={(e) => handleSelectLang(e.target.value === "en" ? "en" : "fr")}',
  '          className="rounded-lg border border-slate-700 bg-slate-950/90 px-2.5 py-1.5 text-xs text-slate-100 focus:border-indigo-500 focus:outline-none"',
  '        >',
  '          <option value="fr">Francais</option>',
  '          <option value="en">English</option>',
  '        </select>',
  '',
  '        <button',
  '          type="button"',
  '          onClick={handleLogout}',
  '          disabled={signingOut}',
  '          className="rounded-lg border border-rose-500/40 bg-rose-950/30 px-3 py-1.5 text-xs font-medium text-rose-200 hover:bg-rose-900/40 disabled:opacity-50"',
  '        >',
  '          {labels.logout}',
  '        </button>',
  '      </div>',
  '    </header>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($headerPath, ($headerLines -join "`n") + "`n", $utf8NoBom)

# 3. Ecrire PageFooter.tsx
$footerPath = Join-Path $projectRoot "src\components\PageFooter.tsx"
$footerLines = @(
  '"use client";',
  '',
  'import React, { useEffect, useState } from "react";',
  'import { createClient } from "@/lib/supabase/client";',
  'import { PAGE_LAST_UPDATED_DE, type PageTimestampKey } from "@/lib/page-timestamps";',
  '',
  'export function PageFooter({',
  '  pageKey,',
  '  lang = "fr",',
  '}: {',
  '  pageKey: PageTimestampKey;',
  '  lang?: string;',
  '}) {',
  '  const [label, setLabel] = useState<string>(',
  '    lang === "en" ? "Last updated (Germany time):" : "Derniere modification de cette page :"',
  '  );',
  '',
  '  useEffect(() => {',
  '    let active = true;',
  '    const supabase = createClient();',
  '    const effectiveLang = lang === "en" ? "en" : "fr";',
  '',
  '    setLabel(',
  '      effectiveLang === "en"',
  '        ? "Last updated (Germany time):"',
  '        : "Derniere modification de cette page :"',
  '    );',
  '',
  '    supabase',
  '      .from("ui_translations")',
  '      .select("translation_value")',
  '      .eq("lang", effectiveLang)',
  '      .eq("translation_key", "footer.last_updated")',
  '      .maybeSingle()',
  '      .then(({ data, error }) => {',
  '        if (!active || error) return;',
  '        if (data && typeof data.translation_value === "string" && data.translation_value.trim()) {',
  '          setLabel(data.translation_value);',
  '        }',
  '      });',
  '',
  '    return () => {',
  '      active = false;',
  '    };',
  '  }, [lang]);',
  '',
  '  const stamp = PAGE_LAST_UPDATED_DE[pageKey];',
  '  if (!stamp) return null;',
  '',
  '  return (',
  '    <footer className="relative z-10 mx-auto mt-10 w-full max-w-6xl border-t border-slate-800/70 pt-4 pb-6 text-center text-[11px] text-slate-400">',
  '      <span>{label} </span>',
  '      <span className="font-mono text-slate-300">{stamp}</span>',
  '    </footer>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($footerPath, ($footerLines -join "`n") + "`n", $utf8NoBom)

# 4. Mettre a jour chaque page : ArenaBackdrop + ArenaHeader (sauf login) + PageFooter sur chaque </main>
foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $raw = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"
  $lines = $raw -split "`n"
  $langVar = if ($pKey -eq "hall-of-fame") { "lang" } else { "uiLang" }
  $footerTag = ('<PageFooter pageKey="{0}" lang={{{1}}} />' -f $pKey, $langVar)
  $headerTag = ('<ArenaHeader lang={{{0}}} onLangChange={{(next) => handleLangChange(next as UiLang)}} />' -f $langVar)

  $cleaned = New-Object System.Collections.Generic.List[string]
  foreach ($ln in $lines) {
    $tr = $ln.Trim()
    if ($tr.StartsWith("<PageFooter ")) { continue }
    if ($tr.StartsWith("<ArenaHeader ")) { continue }
    if ($tr.StartsWith("<ArenaBackdrop ")) { continue }
    if ($tr -eq 'import { PageFooter } from "@/components/PageFooter";') { continue }
    if ($tr -eq 'import { ArenaHeader } from "@/components/ArenaHeader";') { continue }
    if ($tr -eq 'import { ArenaBackdrop } from "@/components/ArenaBackdrop";') { continue }
    if ($tr -match '^<option\s+value="(de|es)"') { continue }

    $cur = $ln
    if ($pKey -eq "profil" -and $cur.Contains('saving ? (lang === "en"')) {
      $cur = $cur.Replace('saving ? (lang === "en"', 'saving ? (uiLang === "en"')
    }
    if ($pKey -eq "profil" -and $cur.Contains('{saving ? "Enregistrement en cours..." : t.saveProfileBtn}')) {
      $cur = $cur.Replace(
        '{saving ? "Enregistrement en cours..." : t.saveProfileBtn}',
        '{saving ? (uiLang === "en" ? "Saving..." : "Enregistrement en cours...") : t.saveProfileBtn}'
      )
    }
    $cleaned.Add($cur)
  }

  # Injecter imports juste apres "use client";
  $withImports = New-Object System.Collections.Generic.List[string]
  $insertedTop = $false
  foreach ($ln in $cleaned) {
    $withImports.Add($ln)
    if (-not $insertedTop -and $ln.Trim() -eq '"use client";') {
      $withImports.Add("")
      $withImports.Add('import { ArenaBackdrop } from "@/components/ArenaBackdrop";')
      $withImports.Add('import { ArenaHeader } from "@/components/ArenaHeader";')
      $withImports.Add('import { PageFooter } from "@/components/PageFooter";')
      $insertedTop = $true
    }
  }
  if (-not $insertedTop) {
    $withImports.Insert(0, 'import { PageFooter } from "@/components/PageFooter";')
    $withImports.Insert(0, 'import { ArenaHeader } from "@/components/ArenaHeader";')
    $withImports.Insert(0, 'import { ArenaBackdrop } from "@/components/ArenaBackdrop";')
  }

  # Placer ArenaBackdrop juste apres chaque ouverture <main ...>
  # Placer ArenaHeader juste apres <main ...> uniquement sur les vues connectees / pages secondaires (pas l'ecran de login)
  # Placer PageFooter juste avant chaque fermeture </main>
  $finalLines = New-Object System.Collections.Generic.List[string]
  $mainIndex = 0
  foreach ($ln in $withImports) {
    $tr = $ln.Trim()

    if ($tr.StartsWith("<main")) {
      $mainIndex++
      $indent = ""
      if ($ln -match '^([ \t]*)<main') {
        $indent = $matches[1]
      }
      $finalLines.Add($ln)
      $finalLines.Add($indent + "  <ArenaBackdrop />")

      # Sur home (page.tsx) : main #1 = chargement, main #2 = login (sans header), main #3 = arene connectee (avec header)
      # Sur les autres pages : main #1 = page connectee / secondaire (avec header)
      $shouldShowHeader = if ($pKey -eq "home") { $mainIndex -ge 3 } else { $true }
      if ($shouldShowHeader) {
        $finalLines.Add($indent + "  " + $headerTag)
      }
      continue
    }

    if ($tr -eq "</main>") {
      $indent = ""
      if ($ln -match '^([ \t]*)</main>') {
        $indent = $matches[1]
      }
      $finalLines.Add($indent + "  " + $footerTag)
      $finalLines.Add($ln)
      continue
    }

    $finalLines.Add($ln)
  }

  [System.IO.File]::WriteAllText($pPath, (($finalLines.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey mis a jour avec header, backdrop et footer." -ForegroundColor Green
}

# 5. Ecrire les horodatages finaux en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - Horodatages en heure allemande mis a jour dans $tsLibPath." -ForegroundColor Green