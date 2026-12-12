$ErrorActionPreference = "Stop"
$projectRoot = "C:\debat-ia-web"
$routePath = Join-Path $projectRoot "src\app\api\debate\route.ts"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $routePath)) {
  Write-Error "Fichier introuvable : $routePath"
}

$raw = [System.IO.File]::ReadAllText($routePath, [System.Text.Encoding]::UTF8)

$startToken = '    if (step === "load") {'
$endToken = '    if (step === "delete") {'

$startIdx = $raw.IndexOf($startToken)
$endIdx = $raw.IndexOf($endToken)

if ($startIdx -ge 0 -and $endIdx -gt $startIdx) {
  $safeLoadBlock = @'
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
            { error: `Erreur lecture messages : ${msgErr.message}` },
            { status: 500 }
          );
        }

        const { data: evaluations, error: evalErr } = await supabase
          .from("debate_evaluations")
          .select("*")
          .eq("debate_id", debateId);

        if (evalErr) {
          return NextResponse.json(
            { error: `Erreur lecture évaluations : ${evalErr.message}` },
            { status: 500 }
          );
        }

        return NextResponse.json({
          debate: normalizedDebate,
          messages: messages ?? [],
          evaluations: evaluations ?? [],
        });
      } catch (err: unknown) {
        const message =
          err instanceof Error ? err.message : "Erreur inattendue lors du chargement.";
        return NextResponse.json({ error: message }, { status: 500 });
      }
    }

'@

  $updated = $raw.Substring(0, $startIdx) + $safeLoadBlock + $raw.Substring($endIdx)
  [System.IO.File]::WriteAllText($routePath, $updated, $utf8NoBom)
  Write-Host "Bloc step === 'load' mis a jour en UTF-8 sans BOM : $routePath" -ForegroundColor Green
} else {
  Write-Warning "Bornes step === 'load' / step === 'delete' introuvables dans : $routePath"
}