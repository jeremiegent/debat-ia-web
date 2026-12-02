import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { GoogleGenAI } from "@google/genai";
import { decryptSecret } from "@/lib/crypto";

export async function POST(req: Request) {
  try {
    let geminiKey = "";
    let openrouterKey = "";

    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace(/^Bearer\s+/i, "").trim();

    try {
      const body = await req.json();
      if (typeof body.geminiKey === "string") geminiKey = body.geminiKey.trim();
      if (typeof body.openrouterKey === "string")
        openrouterKey = body.openrouterKey.trim();
    } catch {
      // Corps vide accepté
    }

    if (
      token &&
      process.env.NEXT_PUBLIC_SUPABASE_URL &&
      process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY &&
      (!geminiKey || !openrouterKey)
    ) {
      const supabase = createClient(
        process.env.NEXT_PUBLIC_SUPABASE_URL,
        process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY,
        { global: { headers: { Authorization: `Bearer ${token}` } } }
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

        if (!geminiKey && storedKeys?.gemini_key_enc) {
          geminiKey = decryptSecret(storedKeys.gemini_key_enc);
        }
        if (!openrouterKey && storedKeys?.openrouter_key_enc) {
          openrouterKey = decryptSecret(storedKeys.openrouter_key_enc);
        }
      }
    }

    if (!geminiKey && process.env.GEMINI_API_KEY) {
      geminiKey = process.env.GEMINI_API_KEY.trim();
    }
    if (!openrouterKey && process.env.OPENROUTER_API_KEY) {
      openrouterKey = process.env.OPENROUTER_API_KEY.trim();
    }

    const geminiModels: string[] = [];
    let geminiError: string | null = null;

    if (geminiKey) {
      try {
        const ai = new GoogleGenAI({ apiKey: geminiKey });
        const pager = await ai.models.list({ config: { pageSize: 100 } });
        for await (const m of pager) {
          const rawName = typeof m.name === "string" ? m.name : "";
          const cleanId = rawName.replace(/^models\//, "").trim();
          const actions = Array.isArray(m.supportedActions)
            ? m.supportedActions
            : [];
          const supportsGen =
            actions.length === 0 || actions.includes("generateContent");
          if (cleanId && supportsGen && !geminiModels.includes(cleanId)) {
            geminiModels.push(cleanId);
          }
        }
      } catch (err: unknown) {
        geminiError =
          err instanceof Error
            ? err.message
            : "Impossible de récupérer les modèles Gemini.";
      }
    } else {
      geminiError = "Clé Gemini absente.";
    }

    const openrouterFreeModels: string[] = [];
    let openrouterError: string | null = null;

    try {
      const headers: Record<string, string> = {};
      if (openrouterKey) {
        headers.Authorization = `Bearer ${openrouterKey}`;
      }
      const res = await fetch("https://openrouter.ai/api/v1/models", {
        headers,
        cache: "no-store",
      });

      if (!res.ok) {
        openrouterError = `OpenRouter HTTP ${res.status}`;
      } else {
        const json = (await res.json()) as {
          data?: Array<{
            id?: string;
            pricing?: { prompt?: string; completion?: string };
          }>;
        };
        for (const item of json.data ?? []) {
          const id = typeof item.id === "string" ? item.id.trim() : "";
          if (!id) continue;
          const isFreePricing =
            item.pricing?.prompt === "0" && item.pricing?.completion === "0";
          const isFreeVariant = id.endsWith(":free") || id === "openrouter/free";
          if ((isFreeVariant || isFreePricing) && !openrouterFreeModels.includes(id)) {
            openrouterFreeModels.push(id);
          }
        }
      }
    } catch (err: unknown) {
      openrouterError =
        err instanceof Error
          ? err.message
          : "Impossible de récupérer les modèles OpenRouter.";
    }

    return NextResponse.json({
      geminiModels,
      openrouterFreeModels,
      geminiError,
      openrouterError,
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur serveur.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}