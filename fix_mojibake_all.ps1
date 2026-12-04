$ErrorActionPreference = "Stop"
$ProjectRoot = "C:\debat-ia-web"

function Write-Utf8NoBom {
  param(
    [string]$RelPath,
    [string]$Content
  )
  $FullPath = Join-Path -Path $ProjectRoot -ChildPath $RelPath
  $Parent = Split-Path -Parent $FullPath
  if (-not (Test-Path $Parent)) {
    New-Item -ItemType Directory -Force -Path $Parent | Out-Null
  }
  $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
  Write-Host "  [OK] $RelPath" -ForegroundColor Green
}

function Repair-MojibakeInFile {
  param(
    [string]$RelPath
  )
  $FullPath = Join-Path -Path $ProjectRoot -ChildPath $RelPath
  if (-not (Test-Path $FullPath)) {
    Write-Host "  [SKIP] $RelPath (introuvable)" -ForegroundColor Yellow
    return
  }
  $rawBytes = [System.IO.File]::ReadAllBytes($FullPath)
  $text = [System.Text.Encoding]::UTF8.GetString($rawBytes)

  # Si des sequences UTF-8 ont ete lues en Latin1/Windows-1252 puis re-encodees en UTF-8
  if ($text.Contains([char]0x00C3) -or $text.Contains([char]0x00C2) -or $text.Contains([char]0x00E2)) {
    $win1252 = [System.Text.Encoding]::GetEncoding(1252)
    $repaired = $text
    for ($pass = 0; $pass -lt 2; $pass++) {
      $bytes1252 = $win1252.GetBytes($repaired)
      $candidate = [System.Text.Encoding]::UTF8.GetString($bytes1252)
      if (-not $candidate.Contains([char]0xFFFD)) {
        $repaired = $candidate
      } else {
        break
      }
    }
    $text = $repaired
  }

  $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($FullPath, $text, $Utf8NoBom)
  Write-Host "  [REPAIRED UTF-8] $RelPath" -ForegroundColor Green
}

Write-Host "Reparation UTF-8 sans BOM des fichiers source..." -ForegroundColor Cyan

$targets = @(
  "src\app\page.tsx",
  "src\app\hall-of-fame\page.tsx",
  "src\app\documentation\page.tsx",
  "src\app\guide-cles\page.tsx",
  "src\app\profil\page.tsx",
  "src\app\reinitialiser-mot-de-passe\page.tsx",
  "src\lib\i18n.ts",
  "src\lib\taxonomy.ts",
  "src\app\api\debate\route.ts"
)

foreach ($t in $targets) {
  Repair-MojibakeInFile -RelPath $t
}

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}