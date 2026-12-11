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

Write-Host "Correction detection dynamique des modeles Gemini..." -ForegroundColor Cyan

$modelsRouteCode = @'
import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { GoogleGenAI } from "@google/genai";
import { decryptSecret } from "@/lib/crypto";

const DEFAULT_GEMINI_CANDIDATES = [
  "gemini-2.5-flash",
  "gemini-2.5-flash-lite",
  "gemini-2.0-flash",
];

function isGeminiModelName(modelId: string): boolean {
  const lower = modelId.toLowerCase();
  if (!lower.includes("gemini")) return false;
  if (
    lower.includes("embedding") ||
    lower.includes("imagen") ||
    lower.includes("veo") ||
    lower.includes("aqa")
  ) {
    return false;
  }
  return true;
}

export async function discoverGeminiModelsWithDiagnostics(apiKey: string): Promise<{
  models: string[];
  diagnostic?: string;
}> {
  const trimmedKey = (apiKey || "").trim();
  if (!trimmedKey) {
    return {
      models: [],
      diagnostic: "Cle API Gemini absente ou vide.",
    };
  }

  try {
    const ai = new GoogleGenAI({ apiKey: trimmedKey });
    const discovered: string[] = [];
    const pager = await ai.models.list({ config: { pageSize: 100 } });

    for await (const m of pager) {
      const rawName = typeof m.name === "string" ? m.name : "";
      const cleanId = rawName.replace(/^models\//, "").trim();
      if (!cleanId || !isGeminiModelName(cleanId)) continue;

      const actions = Array.isArray(m.supportedActions)
        ? m.supportedActions
        : [];
      const supportsGen =
        actions.length === 0 ||
        actions.some((a) => String(a).toLowerCase().includes("generate"));

      if (supportsGen && !discovered.includes(cleanId)) {
        discovered.push(cleanId);
      }
    }

    if (discovered.length > 0) {
      return { models: discovered };
    }

    // Repli si list() ne retourne aucun modele generateContent explicite mais que la cle est presente
    return {
      models: DEFAULT_GEMINI_CANDIDATES,
      diagnostic:
        "Liste Gemini vide via list() : repli sur les modeles Gemini standards.",
    };
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err ?? "Erreur inconnue");
    return {
      models: DEFAULT_GEMINI_CANDIDATES,
      diagnostic: `Echec list() Gemini (${msg}) : repli sur les modeles Gemini standards.`,
    };
  }
}

export async function POST(req: Request) {
  try {
    let bodyGeminiKey = "";
    let bodyOpenRouterKey = "";

    try {
      const body = await req.json();
      if (typeof body?.geminiKey === "string") {
        bodyGeminiKey = body.geminiKey.trim();
      }
      if (typeof body?.openrouterKey === "string") {
        bodyOpenRouterKey = body.openrouterKey.trim();
      }
    } catch {
      // Corps vide accepte
    }

    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace(/^Bearer\s+/i, "").trim();

    if ((!bodyGeminiKey || !bodyOpenRouterKey) && token) {
      try {
        const supabase = createClient(
          process.env.NEXT_PUBLIC_SUPABASE_URL!,
          process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
          {
            global: { headers: { Authorization: `Bearer ${token}` } },
          }
        );
        const {
          data: { user },
        } = await supabase.auth.getUser();

        if (user) {
          const { data: storedKeys } = await supabase
            .from("user_api_keys")
            .select("gemini_key_enc, openrouter_key_enc")
            .eq("user_id", user.id)
            .maybeSingle();

          if (!bodyGeminiKey && storedKeys?.gemini_key_enc) {
            bodyGeminiKey = decryptSecret(storedKeys.gemini_key_enc).trim();
          }
          if (!bodyOpenRouterKey && storedKeys?.openrouter_key_enc) {
            bodyOpenRouterKey = decryptSecret(storedKeys.openrouter_key_enc).trim();
          }
        }
      } catch {
        // Ignorer si non authentifie ou sans cle stockee
      }
    }

    const geminiResult = await discoverGeminiModelsWithDiagnostics(bodyGeminiKey);

    let openrouterFreeModels: string[] = ["openrouter/free"];
    try {
      const res = await fetch("https://openrouter.ai/api/v1/models", {
        headers: bodyOpenRouterKey
          ? { Authorization: `Bearer ${bodyOpenRouterKey}` }
          : {},
        cache: "no-store",
      });
      if (res.ok) {
        const json = (await res.json()) as {
          data?: Array<{
            id?: string;
            pricing?: { prompt?: string; completion?: string };
          }>;
        };
        const liveFree: string[] = [];
        for (const item of json.data ?? []) {
          const id = typeof item.id === "string" ? item.id.trim() : "";
          if (!id) continue;
          const isFreePricing =
            item.pricing?.prompt === "0" && item.pricing?.completion === "0";
          const isFreeVariant = id.endsWith(":free") || id === "openrouter/free";
          if ((isFreeVariant || isFreePricing) && !liveFree.includes(id)) {
            liveFree.push(id);
          }
        }
        if (liveFree.length > 0) {
          openrouterFreeModels = liveFree;
        }
      }
    } catch {
      openrouterFreeModels = ["openrouter/free"];
    }

    return NextResponse.json({
      geminiModels: geminiResult.models,
      geminiDiagnostic: geminiResult.diagnostic ?? null,
      openrouterFreeModels,
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur interne.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
'@

Write-Utf8NoBom -RelPath "src\app\api\models\route.ts" -Content $modelsRouteCode

$debatePath = Join-Path -Path $ProjectRoot -ChildPath "src\app\api\debate\route.ts"
if (Test-Path $debatePath) {
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  $debateContent = [System.IO.File]::ReadAllText($debatePath, [System.Text.Encoding]::UTF8)

  $oldBlock = @'
async function discoverLiveGeminiModels(ai: GoogleGenAI): Promise<string[]> {
  try {
    const discovered: string[] = [];
    const pager = await ai.models.list({ config: { pageSize: 100 } });
    for await (const m of pager) {
      const rawName = typeof m.name === "string" ? m.name : "";
      const cleanId = rawName.replace(/^models\//, "").trim();
      const actions = Array.isArray(m.supportedActions) ? m.supportedActions : [];
      const supportsGen =
        actions.length === 0 || actions.includes("generateContent");
      if (cleanId && supportsGen && !discovered.includes(cleanId)) {
        discovered.push(cleanId);
      }
    }
    return discovered;
  } catch {
    return [];
  }
}
'@

  $newBlock = @'
const FALLBACK_GEMINI_MODELS = [
  "gemini-2.5-flash",
  "gemini-2.5-flash-lite",
  "gemini-2.0-flash",
];

async function discoverLiveGeminiModels(ai: GoogleGenAI): Promise<string[]> {
  try {
    const discovered: string[] = [];
    const pager = await ai.models.list({ config: { pageSize: 100 } });
    for await (const m of pager) {
      const rawName = typeof m.name === "string" ? m.name : "";
      const cleanId = rawName.replace(/^models\//, "").trim();
      const lower = cleanId.toLowerCase();
      if (!cleanId || !lower.includes("gemini")) continue;
      if (
        lower.includes("embedding") ||
        lower.includes("imagen") ||
        lower.includes("veo") ||
        lower.includes("aqa")
      ) {
        continue;
      }
      const actions = Array.isArray(m.supportedActions) ? m.supportedActions : [];
      const supportsGen =
        actions.length === 0 ||
        actions.some((a) => String(a).toLowerCase().includes("generate"));
      if (supportsGen && !discovered.includes(cleanId)) {
        discovered.push(cleanId);
      }
    }
    return discovered.length > 0 ? discovered : FALLBACK_GEMINI_MODELS;
  } catch {
    return FALLBACK_GEMINI_MODELS;
  }
}
'@

  if ($debateContent.Contains($oldBlock)) {
    $debateContent = $debateContent.Replace($oldBlock, $newBlock)
    [System.IO.File]::WriteAllText($debatePath, $debateContent, $utf8NoBom)
    Write-Host "  [OK] src\app\api\debate\route.ts" -ForegroundColor Green
  } else {
    Write-Host "  [INFO] Bloc discoverLiveGeminiModels non trouve tel quel dans debate/route.ts" -ForegroundColor Yellow
  }
}

Push-Location $ProjectRoot
try {
  Write-Host "Verification build Next.js..." -ForegroundColor Cyan
  npm run build
  Write-Host "Build local OK !" -ForegroundColor Green
} finally {
  Pop-Location
}