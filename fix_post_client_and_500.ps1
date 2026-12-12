$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$pagePath = Join-Path $projectRoot "src\app\page.tsx"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. Nettoyer src/app/page.tsx (enlever toute fonction/export POST et forcer "use client"; en ligne 1)
if (Test-Path $pagePath) {
  $pageRaw = [System.IO.File]::ReadAllText($pagePath, [System.Text.Encoding]::UTF8)
  $pageClean = [regex]::Replace($pageRaw, '(?ms)^\s*(?:export\s+)?(?:async\s+)?function\s+POST\b[\s\S]*?^\}\s*\r?\n?', '')
  $pageClean = [regex]::Replace($pageClean, '^\s*"use client";\s*(\r?\n)+', '')
  $pageFinal = '"use client";' + "`n`n" + $pageClean.TrimStart() + "`n"
  [System.IO.File]::WriteAllText($pagePath, $pageFinal, $utf8NoBom)
  Write-Host "OK - src/app/page.tsx nettoye en UTF-8 sans BOM." -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $pagePath"
}

# 2. Securiser src/app/api/debate/route.ts pour eviter un 500 sans corps JSON
if (Test-Path $routePath) {
  $routeRaw = [System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)

  $startLoad = '    if (step === "load") {'
  $endLoad = '    if (step === "delete") {'
  $sIdx = $routeRaw.IndexOf($startLoad)
  $eIdx = $routeRaw.IndexOf($endLoad)

  if ($sIdx -ge 0 -and $eIdx -gt $sIdx) {
    $safeLoad = @'
    if (step === "load") {
      try {
        if (!debateId || typeof debateId !== "string") {
          return NextResponse.json({ error: "debateId manquant." }, { status: 400 });
        }

        const { data: debate, error: debateErr } = await supabase
          .from("debates")
          .select("*")
          .eq("id", debateId)
          .single();

        if (debateErr || !debate) {
          return NextResponse.json(
            { error: debateErr?.message || "Débat introuvable ou accès refusé." },
            { status: 404 }
          );
        }

        const normalizedDebate = {
          ...debate,
          domain_id: debate.domain_id || debate.domain || "philosophy-ethics",
          subdomain_id:
            debate.subdomain_id || debate.subdomain || "epistemology-knowledge",
        };

        const { data: messages, error: msgErr } = await supabase
          .from("debate_messages")
          .select("*")
          .eq("debate_id", debateId)
          .order("created_at", { ascending: true });

        if (msgErr) {
          return NextResponse.json(
            { error: `Erreur chargement messages : ${msgErr.message}` },
            { status: 500 }
          );
        }

        const { data: evaluations, error: evalErr } = await supabase
          .from("debate_evaluations")
          .select("*")
          .eq("debate_id", debateId);

        if (evalErr) {
          return NextResponse.json(
            { error: `Erreur chargement évaluations : ${evalErr.message}` },
            { status: 500 }
          );
        }

        return NextResponse.json({
          debate: normalizedDebate,
          messages: messages ?? [],
          evaluations: evaluations ?? [],
        });
      } catch (err: unknown) {
        const msg = err instanceof Error ? err.message : "Erreur chargement débat.";
        return NextResponse.json({ error: msg }, { status: 500 });
      }
    }

'@
    $routeRaw = $routeRaw.Substring(0, $sIdx) + $safeLoad + $routeRaw.Substring($eIdx)
  }

  [System.IO.File]::WriteAllText($routePath, $routeRaw, $utf8NoBom)
  Write-Host "OK - src/app/api/debate/route.ts ecrit en UTF-8 sans BOM." -ForegroundColor Green
} else {
  Write-Warning "Fichier introuvable : $routePath"
}