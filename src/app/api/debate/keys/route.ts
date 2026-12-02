import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { decryptSecret, encryptSecret } from "@/lib/crypto";

function getAuthedSupabase(req: Request) {
  const authHeader = req.headers.get("authorization");
  const token = authHeader?.replace("Bearer ", "");
  if (!token) return null;

  return createClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      global: { headers: { Authorization: `Bearer ${token}` } },
    }
  );
}

export async function GET(req: Request) {
  try {
    const supabase = getAuthedSupabase(req);
    if (!supabase) {
      return NextResponse.json({ error: "Non authentifié." }, { status: 401 });
    }

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const { data, error } = await supabase
      .from("user_api_keys")
      .select("gemini_key_enc, openrouter_key_enc, updated_at")
      .eq("user_id", user.id)
      .maybeSingle();

    if (error) {
      return NextResponse.json(
        { error: `Lecture impossible : ${error.message}` },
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
      return NextResponse.json({ error: "Non authentifié." }, { status: 401 });
    }

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const body = await req.json();
    const geminiKey = typeof body.geminiKey === "string" ? body.geminiKey : "";
    const openrouterKey =
      typeof body.openrouterKey === "string" ? body.openrouterKey : "";

    const geminiKeyEnc = encryptSecret(geminiKey);
    const openrouterKeyEnc = encryptSecret(openrouterKey);

    const { error } = await supabase.from("user_api_keys").upsert(
      {
        user_id: user.id,
        gemini_key_enc: geminiKeyEnc,
        openrouter_key_enc: openrouterKeyEnc,
        updated_at: new Date().toISOString(),
      },
      { onConflict: "user_id" }
    );

    if (error) {
      return NextResponse.json(
        { error: `Enregistrement impossible : ${error.message}` },
        { status: 500 }
      );
    }

    return NextResponse.json({ ok: true });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur chiffrement.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}