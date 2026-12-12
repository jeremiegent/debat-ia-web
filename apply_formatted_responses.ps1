$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $pagePath)) {
  Write-Error "Fichier introuvable : $pagePath"
}

$raw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)

$replacements = @{
  '<p className="text-sm whitespace-pre-line">{framing}</p>'   = '<FormattedLlmResponse content={framing} className="text-sm" />'
  '<p className="text-sm whitespace-pre-line">{entry.text}</p>' = '<FormattedLlmResponse content={entry.text} className="text-sm" />'
  '<p className="text-sm whitespace-pre-line">{card.turn1}</p>' = '<FormattedLlmResponse content={card.turn1} className="text-sm" />'
  '<p className="text-sm whitespace-pre-line">{card.turn2}</p>' = '<FormattedLlmResponse content={card.turn2} className="text-sm" />'
  '<p className="text-sm whitespace-pre-line">{followUp}</p>'  = '<FormattedLlmResponse content={followUp} className="text-sm" />'
  '<p className="text-sm whitespace-pre-line">{summary}</p>'   = '<FormattedLlmResponse content={summary} className="text-sm" />'
}

$count = 0
foreach ($kv in $replacements.GetEnumerator()) {
  if ($raw.Contains($kv.Key)) {
    $raw = $raw.Replace($kv.Key, $kv.Value)
    $count++
  }
}

[System.IO.File]::WriteAllText($pagePath, $raw, $utf8NoBom)
Write-Host "OK - $count blocs convertis vers FormattedLlmResponse en UTF-8 sans BOM." -ForegroundColor Green