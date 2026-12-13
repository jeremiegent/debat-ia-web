$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$hofPath = Join-Path $projectRoot "src\app\hall-of-fame\page.tsx"
$tsLibPath = Join-Path $projectRoot "src\lib\page-timestamps.ts"

if (-not (Test-Path $hofPath)) {
  throw "Fichier introuvable : $hofPath"
}

$raw = ([System.IO.File]::ReadAllText($hofPath, [System.Text.Encoding]::UTF8)) -replace "`r`n", "`n"

# Remplacer useMemo(() => getDefaultDateRange(), []) par un useEffect cote client
$oldRangeHook = @'
  const defaultRange = useMemo(() => getDefaultDateRange(), []);

  const [items, setItems] = useState<EnrichedEvaluation[]>([]);
  const [rawDbCount, setRawDbCount] = useState<number>(0);
  const [loading, setLoading] = useState<boolean>(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const loadedOnceRef = useRef<boolean>(false);

  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [selectedModel, setSelectedModel] = useState<string>("all");
  const [winnersOnly, setWinnersOnly] = useState<boolean>(false);
  const [dateFrom, setDateFrom] = useState<string>(defaultRange.from);
  const [dateTo, setDateTo] = useState<string>(defaultRange.to);
'@ -replace "`r`n", "`n"

$newRangeHook = @'
  const [items, setItems] = useState<EnrichedEvaluation[]>([]);
  const [rawDbCount, setRawDbCount] = useState<number>(0);
  const [loading, setLoading] = useState<boolean>(true);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const loadedOnceRef = useRef<boolean>(false);

  const [selectedDomain, setSelectedDomain] = useState<string>("all");
  const [selectedSubdomain, setSelectedSubdomain] = useState<string>("all");
  const [selectedModel, setSelectedModel] = useState<string>("all");
  const [winnersOnly, setWinnersOnly] = useState<boolean>(false);
  const [dateFrom, setDateFrom] = useState<string>("");
  const [dateTo, setDateTo] = useState<string>("");

  useEffect(() => {
    const range = getDefaultDateRange();
    setDateFrom((prev) => prev || range.from);
    setDateTo((prev) => prev || range.to);
  }, []);
'@ -replace "`r`n", "`n"

if ($raw.Contains($oldRangeHook)) {
  $raw = $raw.Replace($oldRangeHook, $newRangeHook)
} else {
  $raw = $raw.Replace('const defaultRange = useMemo(() => getDefaultDateRange(), []);', '')
  $raw = $raw.Replace('useState<string>(defaultRange.from)', 'useState<string>("")')
  $raw = $raw.Replace('useState<string>(defaultRange.to)', 'useState<string>("")')
}

[System.IO.File]::WriteAllText($hofPath, $raw.TrimEnd() + "`n", $utf8NoBom)
Write-Host "OK - getDefaultDateRange deplace dans useEffect dans src/app/hall-of-fame/page.tsx." -ForegroundColor Green

# Mettre a jour src/lib/page-timestamps.ts en heure allemande (Europe/Berlin) en UTF-8 sans BOM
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
    $line = '  "' + $key + '": "' + (Format-BerlinDateTime $lw) + '",'
    $tsLines += $line
  } else {
    $line = '  "' + $key + '": "",'
    $tsLines += $line
  }
}
$tsLines += "};"
[System.IO.File]::WriteAllText($tsLibPath, ($tsLines -join "`n") + "`n", $utf8NoBom)
Write-Host "OK - page-timestamps.ts mis a jour." -ForegroundColor Green