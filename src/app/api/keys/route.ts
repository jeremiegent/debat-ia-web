import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { decryptSecret, encryptSecret } from "@/lib/crypto";

function getAuthedSupabase(req: Request) {
  const authHeader = req.headers.get("authorization");
  const token = authHeader?.replace(/^Bearer\s+/i, "").trim();
  if (!token) return null;

  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !anonKey) return null;

  return createClient(url, anonKey, {
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
}

export async function GET(req: Request) {
  try {
    const supabase = getAuthedSupabase(req);
    if (!supabase) {
      return NextResponse.json(
        { error: "Non authentifié ou configuration Supabase manquante." },
        { status: 401 }
      );
    }

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json(
        { error: userError?.message || "Session invalide." },
        { status: 401 }
      );
    }

    const { data, error } = await supabase
      .from("user_api_keys")
      .select(
        "gemini_key_enc, openrouter_key_enc, token_budget, tokens_used, updated_at"
      )
      .eq("user_id", user.id)
      .maybeSingle();

    if (error) {
      return NextResponse.json(
        {
          error: `Lecture Supabase (user_api_keys) impossible : ${error.message}`,
        },
        { status: 500 }
      );
    }

    const geminiKey = data?.gemini_key_enc
      ? decryptSecret(data.gemini_key_enc)
      : "";
    const openrouterKey = data?.openrouter_key_enc
      ? decryptSecret(data.openrouter_key_enc)
      : "";

    return NextResponse.json({
      geminiKey,
      openrouterKey,
      tokenBudget:
        typeof data?.token_budget === "number" && data.token_budget > 0
          ? data.token_budget
          : 100000,
      tokensUsed:
        typeof data?.tokens_used === "number" && data.tokens_used >= 0
          ? data.tokens_used
          : 0,
      updatedAt: data?.updated_at ?? null,
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur serveur.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}

export async function POST(req: Request) {
  try {
    const supabase = getAuthedSupabase(req);
    if (!supabase) {
      return NextResponse.json(
        { error: "Non authentifié ou configuration Supabase manquante." },
        { status: 401 }
      );
    }

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json(
        { error: userError?.message || "Session invalide." },
        { status: 401 }
      );
    }

    const body = await req.json();
    const hasGeminiKey = typeof body.geminiKey === "string";
    const hasOpenRouterKey = typeof body.openrouterKey === "string";
    const hasTokenBudget = typeof body.tokenBudget === "number";
    const hasTokensUsed = typeof body.tokensUsed === "number";

    const { data: existing } = await supabase
      .from("user_api_keys")
      .select("gemini_key_enc, openrouter_key_enc, token_budget, tokens_used")
      .eq("user_id", user.id)
      .maybeSingle();

    const geminiKeyEnc = hasGeminiKey
      ? encryptSecret(body.geminiKey)
      : (existing?.gemini_key_enc ?? null);
    const openrouterKeyEnc = hasOpenRouterKey
      ? encryptSecret(body.openrouterKey)
      : (existing?.openrouter_key_enc ?? null);

    const tokenBudget = hasTokenBudget
      ? Math.max(0, Math.round(body.tokenBudget))
      : (existing?.token_budget ?? 100000);
    const tokensUsed = hasTokensUsed
      ? Math.max(0, Math.round(body.tokensUsed))
      : (existing?.tokens_used ?? 0);

    const { error } = await supabase.from("user_api_keys").upsert(
      {
        user_id: user.id,
        gemini_key_enc: geminiKeyEnc,
        openrouter_key_enc: openrouterKeyEnc,
        token_budget: tokenBudget,
        tokens_used: tokensUsed,
        updated_at: new Date().toISOString(),
      },
      { onConflict: "user_id" }
    );

    if (error) {
      return NextResponse.json(
        {
          error: `Enregistrement Supabase (user_api_keys) impossible : ${error.message}`,
        },
        { status: 500 }
      );
    }

    return NextResponse.json({ ok: true, tokenBudget, tokensUsed });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur chiffrement.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}