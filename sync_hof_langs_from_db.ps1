$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $hofPath)) {
  Write-Error "Fichier introuvable : $hofPath"
}

$raw = [System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)

# Remplacer le bloc <select ...> des langues codées en dur par un rendu dynamique depuis dbLabels / availableLangs
$selectPattern = '<select[\s\S]*?onChange=\{\(e\) => handleLangChange\([\s\S]*?\)\}[\s\S]*?>[\s\S]*?</select>'
$dynamicSelect = @'
<select
              aria-label={tr("ui.uiLangLabel")}
              value={lang}
              onChange={(e) => handleLangChange(e.target.value as UiLang)}
              className="rounded-lg border border-slate-700 bg-slate-900 px-3 py-1.5 text-sm text-slate-100"
            >
              {availableLangs.map((code) => (
                <option key={code} value={code}>
                  {dbLabels[`lang.${code}`] || (code === "fr" ? "Français" : code === "en" ? "English" : code.toUpperCase())}
                </option>
              ))}
            </select>
'@

if ($raw -match $selectPattern) {
  $raw = [regex]::Replace($raw, $selectPattern, $dynamicSelect, 1)
}

if ($raw -notmatch 'const \[availableLangs') {
  $stateAnchor = 'const \[dbLabels, setDbLabels\] = useState<Record<string, string>>\(\{\}\);'
  if ($raw -match $stateAnchor) {
    $raw = [regex]::Replace(
      $raw,
      $stateAnchor,
      "const [dbLabels, setDbLabels] = useState<Record<string, string>>({});`n  const [availableLangs, setAvailableLangs] = useState<string[]>([`"fr`", `"en`"]);",
      1
    )
  }
}

if ($raw -notmatch 'from\("ui_translations"\)\s*\.select\("lang, translation_key, translation_value"\)') {
  $fetchTarget = '\.from\("ui_translations"\)\s*\.select\("translation_key, translation_value"\)\s*\.eq\("lang", activeLang\);'
  $fetchReplacement = @'
.from("ui_translations")
          .select("lang, translation_key, translation_value");
'@
  if ($raw -match $fetchTarget) {
    $raw = [regex]::Replace($raw, $fetchTarget, $fetchReplacement, 1)
    $raw = $raw -replace 'if \(!error && Array\.isArray\(data\)\) \{\s*const map: Record<string, string> = \{\};\s*for \(const row of data\) \{\s*if \(row\.translation_key && typeof row\.translation_value === "string"\) \{\s*map\[row\.translation_key\] = row\.translation_value;\s*\}\s*\}\s*setDbLabels\(map\);\s*\}', @'
if (!error && Array.isArray(data)) {
          const map: Record<string, string> = {};
          const langsSet = new Set<string>();
          for (const row of data) {
            if (typeof row.lang === "string" && row.lang.trim()) {
              langsSet.add(row.lang.trim());
            }
            if (row.lang === activeLang && row.translation_key && typeof row.translation_value === "string") {
              map[row.translation_key] = row.translation_value;
            }
          }
          if (langsSet.size > 0) {
            setAvailableLangs(Array.from(langsSet));
          }
          setDbLabels(map);
        }
'@
  }
}

[System.IO.File]::WriteAllText($hofPath, $raw, $utf8NoBom)
Write-Host "OK - Hall of Fame synchronisé sur ui_translations en UTF-8 sans BOM." -ForegroundColor Green