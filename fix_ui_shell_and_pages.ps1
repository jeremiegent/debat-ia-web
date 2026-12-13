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

# 1. Restaurer hall-of-fame, documentation et guide-cles depuis le zip uniquement s'ils sont vides ou trop courts
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipCandidates = @(
  (Get-ChildItem -Path (Join-Path $env:USERPROFILE "Downloads") -Filter "debat-ia-web-source_*.zip" -ErrorAction SilentlyContinue),
  (Get-ChildItem -Path "C:\debat-ia-web-export" -Filter "debat-ia-web-source_*.zip" -ErrorAction SilentlyContinue)
) | Where-Object { $_ -ne $null } | Sort-Object LastWriteTime -Descending | Select-Object -First 1

if ($zipCandidates) {
  $zip = [System.IO.Compression.ZipFile]::OpenRead($zipCandidates.FullName)
  try {
    foreach ($checkKey in @("hall-of-fame", "documentation", "guide-cles")) {
      $targetFile = $pages[$checkKey]
      $needsRestore = (-not (Test-Path $targetFile)) -or ((Get-Item $targetFile).Length -lt 500)
      if ($needsRestore) {
        $entryName = switch ($checkKey) {
          "hall-of-fame"  { "src/app/hall-of-fame/page.tsx" }
          "documentation" { "src/app/documentation/page.tsx" }
          "guide-cles"    { "src/app/guide-cles/page.tsx" }
        }
        $entry = $zip.GetEntry($entryName)
        if (-not $entry) { $entry = $zip.GetEntry(($entryName -replace "/", "\")) }
        if ($entry) {
          $sr = New-Object System.IO.StreamReader($entry.Open(), [System.Text.Encoding]::UTF8)
          try {
            $txt = ($sr.ReadToEnd()) -replace "`r`n", "`n"
          } finally {
            $sr.Close()
          }
          $dir = Split-Path -Parent $targetFile
          if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
          [System.IO.File]::WriteAllText($targetFile, $txt, $utf8NoBom)
          Write-Host "Restaure $checkKey depuis $($zipCandidates.Name)" -ForegroundColor Yellow
        }
      }
    }
  } finally {
    $zip.Dispose()
  }
}

# 2. ArenaBackdrop (n'affecte pas le centrage flex de la page de login)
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
  '        className="absolute inset-0 bg-cover bg-center bg-no-repeat opacity-25"',
  '        style={{ backgroundImage: "url(\x27/images/arena-bg.png\x27)" }}',
  '      />',
  '      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/85 via-slate-950/80 to-slate-950/95" />',
  '    </div>',
  '  );',
  '}'
)
[System.IO.File]::WriteAllText($backdropPath, ($backdropLines -join "`n") + "`n", $utf8NoBom)

# 3. ArenaHeader : un seul lien Arene, sous-menu Cles sous Documentation, email du compte logue a cote de Logout
$headerPath = Join-Path $projectRoot "src\components\ArenaHeader.tsx"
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
  '    <header className="relative z-20 mx-auto mb-6 flex w-full max-w-6xl flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-800/80 bg-slate-900/80 px-4 py-3 backdrop-blur-md">',
  '      <nav aria-label="Primary" className="flex flex-wrap items-center gap-1.5">',
  '        <Link',
  '          href="/"',
  '          className={',
  '            arenaActive',
  '              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-300 hover:bg-slate-800/80 hover:text-white"',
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
  '              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-300 hover:bg-slate-800/80 hover:text-white"',
  '          }',
  '        >',
  '          {labels.hallOfFame}',
  '        </Link>',
  '',
  '        <div',
  '          className="relative"',
  '          onMouseEnter={() => setDocsOpen(true)}',
  '          onMouseLeave={() => setDocsOpen(false)}',
  '        >',
  '          <div className="flex items-center">',
  '            <Link',
  '              href="/documentation"',
  '              className={',
  '                docsActive',
  '                  ? "rounded-l-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '                  : "rounded-l-lg px-3 py-1.5 text-xs font-medium text-slate-300 hover:bg-slate-800/80 hover:text-white"',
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
  '                  : "rounded-r-lg px-2 py-1.5 text-xs text-slate-400 hover:bg-slate-800/80 hover:text-white"',
  '              }',
  '            >',
  '              v',
  '            </button>',
  '          </div>',
  '',
  '          {docsOpen && (',
  '            <div className="absolute left-0 top-full z-30 mt-1 min-w-44 rounded-xl border border-slate-700/80 bg-slate-900/95 p-1.5 shadow-xl backdrop-blur-md">',
  '              <Link',
  '                href="/documentation"',
  '                onClick={() => setDocsOpen(false)}',
  '                className="block rounded-lg px-3 py-2 text-xs text-slate-200 hover:bg-slate-800"',
  '              >',
  '                {labels.docs}',
  '              </Link>',
  '              <Link',
  '                href="/guide-cles"',
  '                onClick={() => setDocsOpen(false)}',
  '                className="block rounded-lg px-3 py-2 text-xs text-indigo-200 hover:bg-slate-800"',
  '              >',
  '                {labels.keysGuide}',
  '              </Link>',
  '            </div>',
  '          )}',
  '        </div>',
  '',
  '        <Link',
  '          href="/profil"',
  '          className={',
  '            profileActive',
  '              ? "rounded-lg border border-indigo-500/50 bg-indigo-500/20 px-3 py-1.5 text-xs font-medium text-white"',
  '              : "rounded-lg px-3 py-1.5 text-xs font-medium text-slate-300 hover:bg-slate-800/80 hover:text-white"',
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
  '          <span className="max-w-48 truncate rounded-lg border border-slate-800 bg-slate-950/80 px-2.5 py-1.5 text-xs text-slate-300" title={userEmail}>',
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

# 4. PageFooter.tsx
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

# 5. Mettre a jour chaque page :
# - Conserver le centrage du login (et placer le footer dedans)
# - Retirer les menus redondants dans l'arene connectee (page.tsx)
# - Ajouter ArenaHeader sur les pages connectees/secondaires (pas sur le login)
foreach ($kv in $pages.GetEnumerator()) {
  $pKey = $kv.Key
  $pPath = $kv.Value
  if (-not (Test-Path $pPath)) { continue }

  $lines = ([System.IO.File]::ReadAllText($pPath, [System.Text.Encoding]::UTF8) -replace "`r`n", "`n") -split "`n"
  $langVar = if ($pKey -eq "hall-of-fame") { "lang" } else { "uiLang" }
  $footerTag = ('<PageFooter pageKey="{0}" lang={{{1}}} />' -f $pKey, $langVar)
  $headerTag = if ($pKey -eq "hall-of-fame") {
    '<ArenaHeader lang={lang} onLangChange={(next) => { setLang(next); if (typeof window !== "undefined") window.localStorage.setItem("debat_ui_lang", next); }} />'
  } elseif ($pKey -eq "home") {
    '<ArenaHeader lang={uiLang} onLangChange={(next) => handleLangChange(next as UiLang)} />'
  } else {
    '<ArenaHeader lang={uiLang} onLangChange={(next) => { const v = next as UiLang; setUiLang(v); if (typeof window !== "undefined") window.localStorage.setItem("debat_ui_lang", v); }} />'
  }

  # Etape A : nettoyage des anciennes balises injectees et des blocs <nav> redondants dans page.tsx
  $cleaned = New-Object System.Collections.Generic.List[string]
  $skipNavDepth = 0

  foreach ($ln in $lines) {
    $tr = $ln.Trim()

    if ($pKey -eq "home" -and $skipNavDepth -gt 0) {
      if ($tr -match '<nav\b') { $skipNavDepth++ }
      if ($tr -match '</nav>') { $skipNavDepth-- }
      continue
    }
    if ($pKey -eq "home" -and $tr -match '<nav\b') {
      $skipNavDepth = 1
      continue
    }

    if ($tr.StartsWith("<PageFooter ")) { continue }
    if ($tr.StartsWith("<ArenaHeader ")) { continue }
    if ($tr.StartsWith("<ArenaBackdrop ")) { continue }
    if ($tr -eq 'import { PageFooter } from "@/components/PageFooter";') { continue }
    if ($tr -eq 'import { ArenaHeader } from "@/components/ArenaHeader";') { continue }
    if ($tr -eq 'import { ArenaBackdrop } from "@/components/ArenaBackdrop";') { continue }
    if ($tr -match '^<option\s+value="(de|es)"') { continue }

    $cleaned.Add($ln)
  }

  # Etape B : reinserer imports propres juste apres "use client";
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

  # Etape C : placer backdrop, header et footer proprement
  # Note : sur la page de login (2e <main> de home), on garde flex-col pour que le contenu reste centre et que le footer s'affiche en bas
  $finalLines = New-Object System.Collections.Generic.List[string]
  $mainIndex = 0
  $isLoginMain = $false

  foreach ($ln in $withImports) {
    $tr = $ln.Trim()

    if ($tr.StartsWith("<main")) {
      $mainIndex++
      $isLoginMain = ($pKey -eq "home" -and $mainIndex -eq 2)
      $curMainLine = $ln
      if ($isLoginMain -and $curMainLine -match 'flex\b' -and -not ($curMainLine -match 'flex-col')) {
        $curMainLine = $curMainLine -replace 'flex\b', 'flex flex-col'
      }

      $indent = ""
      if ($curMainLine -match '^([ \t]*)<main') {
        $indent = $matches[1]
      }
      $finalLines.Add($curMainLine)
      $finalLines.Add($indent + "  <ArenaBackdrop />")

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
      $isLoginMain = $false
      continue
    }

    $finalLines.Add($ln)
  }

  [System.IO.File]::WriteAllText($pPath, (($finalLines.ToArray()) -join "`n") + "`n", $utf8NoBom)
  Write-Host "OK - $pKey mis a jour." -ForegroundColor Green
}

# 6. Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin)
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"
Write-TimestampsFile $tsLibPath
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green