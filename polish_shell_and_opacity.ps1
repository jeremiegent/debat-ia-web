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

# 1. ArenaBackdrop avec meilleure visibilite du fond
$backdropPath = Join-Path $projectRoot "src\components\ArenaBackdrop.tsx"
$backdropLines = @(
  '"use client";',
  '',
  'import React from "react";',
  '',
  'export function ArenaBackdrop() {',
  '  return (',
  '    <div aria-hidden="true" className="pointer-events-none fixed inset-0 z-0 overflow-hidden">',
  '      <div',
  '        className="absolute inset-0 bg-cover bg-center bg-no-repeat opacity-65"',
  '        style={{ backgroundImage: "url(\x27/images/arena-bg.png\x27)" }}',
  '      />',
  '      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/60 via-slate-950/50 to-slate-950/75" />',
  '    </div>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($backdropPath, ($backdropLines -join "`n") + "`n", $utf8NoBom)

# 2. ArenaHeader avec delai de fermeture hover + pont pour descendre vers les sous-menus
$headerPath = Join-Path $projectRoot "src\components\ArenaHeader.tsx"
$headerLines = @(
  '"use client";',
  '',
  'import React, { useEffect, useRef, useState } from "react";',
  'import Link from "next/link";',
  'import { usePathname, useRouter } from "next/navigation";',
  'import { createClient } from "@/lib/supabase/client";',
  '',
  'type HeaderLang = "fr" | "en";',
  '',
  'interface HeaderLabels {',
  '  arena: string;',
  '  hallOfFame: string;',
  '  docs: string;',
  '  keysGuide: string;',
  '  profile: string;',
  '  logout: string;',
  '  langLabel: string;',
  '}',
  '',
  'const DEFAULT_LABELS: Record<HeaderLang, HeaderLabels> = {',
  '  fr: {',
  '    arena: "Arene",',
  '    hallOfFame: "Hall of Fame",',
  '    docs: "Documentation",',
  '    keysGuide: "Guide des cles",',
  '    profile: "Profil",',
  '    logout: "Deconnexion",',
  '    langLabel: "Langue",',
  '  },',
  '  en: {',
  '    arena: "Arena",',
  '    hallOfFame: "Hall of Fame",',
  '    docs: "Documentation",',
  '    keysGuide: "API Keys Guide",',
  '    profile: "Profile",',
  '    logout: "Sign out",',
  '    langLabel: "Language",',
  '  },',
  '};',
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
  '  const [userEmail, setUserEmail] = useState<string | null>(null);',
  '  const [signingOut, setSigningOut] = useState(false);',
  '  const [docsOpen, setDocsOpen] = useState(false);',
  '  const closeTimerRef = useRef<ReturnType<typeof setTimeout> | null>(null);',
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
  '        "nav.keys_guide",',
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
  '          if (row.translation_key === "nav.keys_guide") next.keysGuide = row.translation_value;',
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
  '  const labels: HeaderLabels = {',
  '    ...DEFAULT_LABELS[currentLang],',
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
  '          {labels.arena}',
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
  '          {labels.hallOfFame}',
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
  '              {labels.docs}',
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
  '              v',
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
  '                  {labels.docs}',
  '                </Link>',
  '                <Link',
  '                  href="/guide-cles"',
  '                  onClick={() => setDocsOpen(false)}',
  '                  className="block rounded-lg px-3 py-2 text-xs font-medium text-indigo-200 hover:bg-slate-800"',
  '                >',
  '                  {labels.keysGuide}',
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
  '          {labels.profile}',
  '        </Link>',
  '      </nav>',
  '',
  '      <div className="flex flex-wrap items-center gap-2.5">',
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
  '          {labels.logout}',
  '        </button>',
  '      </div>',
  '    </header>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($headerPath, ($headerLines -join "`n") + "`n", $utf8NoBom)

# 3. Retirer les menus locaux redondants dans page.tsx et profil/page.tsx
# et renforcer la lisibilite / opacite des textes sur hall-of-fame, documentation et guide-cles
foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $out = New-Object System.Collections.Generic.List[string]
  $skipNavDepth = 0
  $skipLocalTopBar = $false

  foreach ($ln in $lines) {
    $tr = $ln.Trim()

    # Supprimer tout <nav ...>...</nav> local dans page.tsx et profil/page.tsx
    if (($pKey -eq "home" -or $pKey -eq "profil") -and $skipNavDepth -gt 0) {
      if ($tr -match '<nav\b') { $skipNavDepth++ }
      if ($tr -match '</nav>') { $skipNavDepth-- }
      continue
    }
    if (($pKey -eq "home" -or $pKey -eq "profil") -and $tr -match '<nav\b') {
      $skipNavDepth = 1
      continue
    }

    # Supprimer les barres d'en-tete locales de navigation dans page.tsx et profil/page.tsx (qui contiennent des liens /profil, /hall-of-fame, /documentation, /guide-cles ou un <select> de langue local)
    if (($pKey -eq "home" -or $pKey -eq "profil") -and -not $skipLocalTopBar) {
      if ($tr -match '^<div className="[^"]*(flex|grid)[^"]*(justify-between|items-center|gap-)[^"]*">' -and ($ln -match 'max-w-6xl|max-w-5xl|max-w-4xl')) {
        # On regarde si ce bloc contient des liens vers /profil, /hall-of-fame, /documentation ou /guide-cles
        $skipLocalTopBar = $true
        $localDivDepth = 1
        $buffer = New-Object System.Collections.Generic.List[string]
        $buffer.Add($ln)
        continue
      }
    }

    $cur = $ln
    if ($pKey -eq "hall-of-fame" -or $pKey -eq "documentation" -or $pKey -eq "guide-cles") {
      $cur = $cur.Replace("text-slate-500", "text-slate-200")
      $cur = $cur.Replace("text-slate-400", "text-slate-100")
      $cur = $cur.Replace("opacity-70", "opacity-100")
      $cur = $cur.Replace("opacity-75", "opacity-100")
      $cur = $cur.Replace("opacity-80", "opacity-100")
    }

    $out.Add($cur)
  }

  # Deuxieme passe ciblee sur page.tsx et profil/page.tsx pour retirer les blocs <div ...> de navigation locale contenant des liens vers /hall-of-fame, /documentation, /guide-cles ou /profil
  if ($pKey -eq "home" -or $pKey -eq "profil") {
    $arr2 = $out.ToArray()
    $out2 = New-Object System.Collections.Generic.List[string]
    $i = 0
    while ($i -lt $arr2.Length) {
      $lineNow = $arr2[$i]
      if ($lineNow.TrimStart().StartsWith("<div") -and ($lineNow -match 'justify-between|flex items-center|gap-2|gap-3')) {
        # Inspecter jusqu'a 25 lignes suivantes pour voir si ce div est une barre de liens de navigation locale
        $lookEnd = [Math]::Min($arr2.Length - 1, $i + 25)
        $windowText = ($arr2[$i..$lookEnd] -join "`n")
        $hasNavLinks = ($windowText -match 'href="/hall-of-fame"' -or $windowText -match 'href="/documentation"' -or $windowText -match 'href="/guide-cles"' -or $windowText -match 'href="/profil"') -and -not ($windowText -match 'ArenaHeader') -and -not ($windowText -match '<main')
        if ($hasNavLinks) {
          $depth = 0
          while ($i -lt $arr2.Length) {
            $openMatches = ([regex]::Matches($arr2[$i], '<div\b')).Count
            $closeMatches = ([regex]::Matches($arr2[$i], '</div>')).Count
            $depth += ($openMatches - $closeMatches)
            $i++
            if ($depth -le 0) { break }
          }
          continue
        }
      }
      $out2.Add($lineNow)
      $i++
    }
    $out = $out2
  }

  [System.IO.File]::WriteAllText($pPath, (($out.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey ajuste." -ForegroundColor Green
}

# 4. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin)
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
foreach ($kv in $pages.GetEnumerator()) {
  $p = $kv.Value
  if (Test-Path $p) {
    $lw = (Get-Item $p).LastWriteTime
    $utcDt = $lw.ToUniversalTime()
    $berlinDt = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $berlinTz)
    $abbr = if ($berlinTz.IsDaylightSavingTime($berlinDt)) { "CEST" } else { "CET" }
    $formatted = ($berlinDt.ToString("yyyy-MM-dd HH:mm") + " " + $abbr)
    $tsLines += ('  "{0}": "{1}",' -f $kv.Key, $formatted)
  } else {
    $tsLines += ('  "{0}": "",' -f $kv.Key)
  }
}
$tsLines += "};"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green