import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { GoogleGenAI } from "@google/genai";
import OpenAI from "openai";

function withTimeout<T>(promise: Promise<T>, ms: number, label: string): Promise<T> {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      reject(new Error(`Délai dépassé (${ms / 1000}s) pour : ${label}`));
    }, ms);
    promise
      .then((val) => {
        clearTimeout(timer);
        resolve(val);
      })
      .catch((err) => {
        clearTimeout(timer);
        reject(err);
      });
  });
}

export async function POST(req: Request) {
  try {
    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace("Bearer ", "");
    if (!token) {
      return NextResponse.json({ error: "Non authentifié." }, { status: 401 });
    }

    const supabase = createClient(
      process.env.NEXT_PUBLIC_SUPABASE_URL!,
      process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
      {
        global: { headers: { Authorization: `Bearer ${token}` } },
      }
    );

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const body = await req.json();
    const { step, debateId, topic, geminiKey, openrouterKey, payload } = body;

    if (!geminiKey || !openrouterKey) {
      return NextResponse.json(
        { error: "Les clés Gemini et OpenRouter sont requises." },
        { status: 400 }
      );
    }

    const ai = new GoogleGenAI({ apiKey: geminiKey });
    const openrouter = new OpenAI({
      baseURL: "https://openrouter.ai/api/v1",
      apiKey: openrouterKey,
    });

    async function askGemini(prompt: string): Promise<string> {
      const models = ["gemini-3.8-flash", "gemini-3.8-flash-lite", "gemini-3.8-pro"];
      for (const model of models) {
        try {
          const res = await withTimeout(
            ai.models.generateContent({ model, contents: prompt }),
            25000,
            `Gemini (${model})`
          );
          if (res.text) return res.text;
        } catch {
          // Essaie le modèle suivant
        }
      }
      const fallback = await withTimeout(
        openrouter.chat.completions.create({
          model: "openrouter/free",
          messages: [{ role: "user", content: prompt }],
        }),
        25000,
        "Secours OpenRouter"
      );
      return fallback.choices[0]?.message?.content ?? "Aucune réponse générée.";
    }

    async function askParticipant(
      preferredModel: string,
      systemPrompt: string,
      userMessage: string
    ): Promise<{ modelUsed: string; text: string }> {
      for (const model of [preferredModel, "openrouter/free"]) {
        try {
          const completion = await withTimeout(
            openrouter.chat.completions.create({
              model,
              messages: [
                { role: "system", content: systemPrompt },
                { role: "user", content: userMessage },
              ],
            }),
            25000,
            `OpenRouter (${model})`
          );
          const text = completion.choices[0]?.message?.content;
          if (text) {
            return { modelUsed: completion.model || model, text };
          }
        } catch {
          // Repli sur openrouter/free
        }
      }
      return {
        modelUsed: "indisponible",
        text: "Aucun modèle gratuit n'a répondu dans le délai imparti.",
      };
    }

    if (step === "create") {
      if (!topic) {
        return NextResponse.json({ error: "Sujet manquant." }, { status: 400 });
      }
      const { data: debate, error } = await supabase
        .from("debates")
        .insert({ user_id: user.id, topic, status: "in_progress" })
        .select()
        .single();

      if (error || !debate) {
        return NextResponse.json(
          { error: `Création impossible : ${error?.message ?? "erreur inconnue"}` },
          { status: 500 }
        );
      }
      return NextResponse.json({ debateId: debate.id });
    }

    if (step === "framing") {
      const framing = await askGemini(
        `Tu es un chef d'orchestre philosophique et scientifique rigoureux.
Sujet soumis : "${topic}"
Formule une problématique binaire et tranchée (4 lignes maximum) opposant deux visions irréconciliables.`
      );
      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 1,
        speaker_role: "orchestrator",
        model_used: "gemini-3.8-flash",
        content: framing,
      });
      return NextResponse.json({ framing });
    }

    if (step === "turn1") {
      const { framing } = payload;
      const repA1 = await askParticipant(
        "meta-llama/llama-3.3-70b-instruct:free",
        "Défends la THÈSE (le 'OUI' radical) avec rigueur. Sois concis (150 mots max), sans formules de politesse.",
        framing
      );
      const repB1 = await askParticipant(
        "qwen/qwen-2.5-72b-instruct:free",
        "Défends l'ANTITHÈSE (le 'NON' radical) avec rigueur. Sois concis (150 mots max), sans formules de politesse.",
        framing
      );
      await supabase.from("debate_messages").insert([
        {
          debate_id: debateId,
          round_number: 1,
          speaker_role: "participant_a",
          model_used: repA1.modelUsed,
          content: repA1.text,
        },
        {
          debate_id: debateId,
          round_number: 1,
          speaker_role: "participant_b",
          model_used: repB1.modelUsed,
          content: repB1.text,
        },
      ]);
      return NextResponse.json({ repA1, repB1 });
    }

    if (step === "followup") {
      const { framing, repA1, repB1 } = payload;
      const followUp = await askGemini(
        `Problématique : ${framing}
Position A (Thèse) : ${repA1.text}
Position B (Antithèse) : ${repB1.text}
Identifie la faille majeure de chaque position et pose une question de relance incisive (4 lignes max).`
      );
      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 2,
        speaker_role: "orchestrator",
        model_used: "gemini-3.8-flash",
        content: followUp,
      });
      return NextResponse.json({ followUp });
    }

    if (step === "turn2") {
      const { framing, repA1, repB1, followUp } = payload;
      const repA2 = await askParticipant(
        "meta-llama/llama-3.3-70b-instruct:free",
        "Défends la THÈSE face à la relance du modérateur. Sois concis (150 mots max).",
        `Problématique : ${framing}\nTa réponse 1 : ${repA1.text}\nRelance : ${followUp}`
      );
      const repB2 = await askParticipant(
        "qwen/qwen-2.5-72b-instruct:free",
        "Défends l'ANTITHÈSE face à la relance du modérateur. Sois concis (150 mots max).",
        `Problématique : ${framing}\nTa réponse 1 : ${repB1.text}\nRelance : ${followUp}`
      );
      await supabase.from("debate_messages").insert([
        {
          debate_id: debateId,
          round_number: 2,
          speaker_role: "participant_a",
          model_used: repA2.modelUsed,
          content: repA2.text,
        },
        {
          debate_id: debateId,
          round_number: 2,
          speaker_role: "participant_b",
          model_used: repB2.modelUsed,
          content: repB2.text,
        },
      ]);
      return NextResponse.json({ repA2, repB2 });
    }

    if (step === "summary") {
      const { framing, repA1, repB1, followUp, repA2, repB2 } = payload;
      const summary = await askGemini(
        `Sujet : ${topic}
Cadrage : ${framing}
A (Tour 1) : ${repA1.text}
B (Tour 1) : ${repB1.text}
Relance : ${followUp}
A (Tour 2) : ${repA2.text}
B (Tour 2) : ${repB2.text}
Rédige un rapport clair en 3 parties :
1. Synthèse de la Thèse (Participant A)
2. Synthèse de l'Antithèse (Participant B)
3. État du consensus et points de blocage persistants.`
      );
      await supabase
        .from("debates")
        .update({ status: "completed", consensus_summary: summary })
        .eq("id", debateId);
      return NextResponse.json({ summary });
    }

    return NextResponse.json({ error: "Étape inconnue." }, { status: 400 });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur interne.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}