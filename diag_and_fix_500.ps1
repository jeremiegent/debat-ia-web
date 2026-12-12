$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$srcDir = Join-Path $projectRoot "src"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

Write-Host "=== Recherche de 'POST' dans src/ ===" -ForegroundColor Cyan
Get-ChildItem -Path $srcDir -Recurse -File -Include *.ts,*.tsx | ForEach-Object {
  $content = [System.IO.File]::ReadAllText($_.FullName, [System.Text.Encoding]::UTF8)
  if ($content -match '\bPOST\b') {
    Write-Host "Fichier contenant POST : $($_.FullName)" -ForegroundColor Yellow
    $lineNum = 0
    foreach ($line in ($content -split "`r?`n")) {
      $lineNum++
      if ($line -match '\bPOST\b') {
        Write-Host "  L$lineNum : $line"
      }
    }
  }
}

if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $pageFixed = $pageRaw `
    -replace "RÃ©ponse", "Réponse" `
    -replace "chargement du dÃ©bat", "chargement du débat" `
    -replace "Erreur chargement dÃ©bat", "Erreur chargement débat"
  [System.IO.File]::WriteAllText($pagePath, $pageFixed, $utf8NoBom)
  Write-Host "OK - src/app/page.tsx ecrit en UTF-8 sans BOM." -ForegroundColor Green
}

if (Test-Path $routePath) {
  $routeRaw = [System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)

  if ($routeRaw -notmatch 'export const runtime\s*=') {
    $routeRaw = "export const runtime = `"nodejs`";`n" + $routeRaw
  }

  # S'assurer que toute erreur dans POST renvoie du JSON (jamais un corps vide)
  $catchPattern = '\}\s*catch\s*\(err:\s*unknown\)\s*\{[\s\S]*?return\s+NextResponse\.json\([\s\S]*?\);\s*\}'
  $safeCatch = @'
} catch (err: unknown) {
    const message =
      err instanceof Error
        ? `${err.name}: ${err.message}`
        : String(err ?? "Erreur interne inconnue.");
    return NextResponse.json({ error: message }, { status: 500 });
  }
'@
  if ($routeRaw -match $catchPattern) {
    $routeRaw = [regex]::Replace($routeRaw, $catchPattern, $safeCatch, 1)
  }

  [System.IO.File]::WriteAllText($routePath, $routeRaw, $utf8NoBom)
  Write-Host "OK - src/app/api/debate/route.ts securise en UTF-8 sans BOM." -ForegroundColor Green
}