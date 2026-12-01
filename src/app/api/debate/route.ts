import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { GoogleGenAI } from "@google/genai";
import OpenAI from "openai";

const PARTICIPANT_POOL = [
  {
    id: "meta-llama/llama-3.3-70b-instruct:free",
    label: "Participant A",
    angle:
      "Adopte une approche fondée sur les preuves empiriques, la méthode scientifique et les mécanismes observables.",
  },
  {
    id: "qwen/qwen-2.5-72b-instruct:free",
    label: "Participant B",
    angle:
      "Adopte une approche philosophique, conceptuelle et épistémologique rigoureuse.",
  },
  {
    id: "mistralai/mistral-small-3.1-24b-instruct:free",
    label: "Participant C",
    angle:
      "Adopte une approche systémique, historique et socioculturelle sur le temps long.",
  },
  {
    id: "google/gemma-3-27b-it:free",
    label: "Participant D",
    angle:
      "Adopte une approche critique et sceptique : interroge les présupposés cachés, les biais et les limites du cadre posé.",
  },
  {
    id: "deepseek/deepseek-r1-0528:free",
    label: "Participant E",
    angle:
      "Adopte une approche prospective, éthique et pragmatique centrée sur les conséquences et cas limites.",
  },
];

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
    const { step, debateId, topic, geminiKey, openrouterKey, participantCount, payload } =
      body;

    // Chargement d'un débat existant depuis Supabase
    if (step === "load") {
      if (!debateId) {
        return NextResponse.json({ error: "debateId manquant." }, { status: 400 });
      }
      const { data: debate, error: debateErr } = await supabase
        .from("debates")
        .select("id, topic, status, consensus_summary, created_at")
        .eq("id", debateId)
        .single();

      if (debateErr || !debate) {
        return NextResponse.json(
          { error: "Débat introuvable ou accès refusé." },
          { status: 404 }
        );
      }

      const { data: messages, error: msgErr } = await supabase
        .from("debate_messages")
        .select("id, round_number, speaker_role, model_used, content, created_at")
        .eq("debate_id", debateId)
        .order("created_at", { ascending: true });

      if (msgErr) {
        return NextResponse.json(
          { error: "Impossible de charger les messages du débat." },
          { status: 500 }
        );
      }

      return NextResponse.json({ debate, messages: messages ?? [] });
    }

    if (!geminiKey || !openrouterKey) {
      return NextResponse.json(
        { error: "Les clés Gemini et OpenRouter sont requises." },
        { status: 400 }
      );
    }

    const count = Math.min(5, Math.max(2, Number(participantCount) || 2));
    const activeParticipants = PARTICIPANT_POOL.slice(0, count);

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
          // Modèle suivant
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
Formule une problématique claire et structurée (4 lignes maximum) qui ouvre un débat multi-perspectives (${count} participants) sans imposer un simple duel binaire.`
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

    // Requête ciblée pour un participant unique (appelée en parallèle par le client)
    if (step === "participant_turn1") {
      const { participantIndex, framing } = payload;
      const p = activeParticipants[participantIndex] ?? activeParticipants[0];
      const sys = `Tu es ${p.label} dans un débat multi-IA. ${p.angle} Sois précis et concis (140 mots max), sans formule d'introduction.`;
      const reply = await askParticipant(p.id, sys, framing);

      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 1,
        speaker_role: `participant_${participantIndex + 1}`,
        model_used: reply.modelUsed,
        content: reply.text,
      });

      return NextResponse.json({
        index: participantIndex,
        label: p.label,
        angle: p.angle,
        modelUsed: reply.modelUsed,
        text: reply.text,
      });
    }

    if (step === "followup") {
      const { framing, replies1 } = payload;
      const formatted = (replies1 as Array<{ label: string; text: string }>)
        .map((r) => `- ${r.label} : ${r.text}`)
        .join("\n");

      const followUp = await askGemini(
        `Problématique : ${framing}

Contributions du Tour 1 :
${formatted}

Analyse les convergences, divergences et angles morts de cet éventail d'arguments, puis pose une question de relance incisive (4 lignes max) invitant chaque participant à répondre aux tensions soulevées.`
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

    if (step === "participant_turn2") {
      const { participantIndex, framing, reply1Text, followUp } = payload;
      const p = activeParticipants[participantIndex] ?? activeParticipants[0];
      const sys = `Tu es ${p.label}. ${p.angle} Réponds à la relance du modérateur et aux autres points de vue avec rigueur (140 mots max).`;
      const msg = `Problématique : ${framing}\nTa contribution Tour 1 : ${reply1Text}\nRelance du modérateur : ${followUp}`;
      const reply = await askParticipant(p.id, sys, msg);

      await supabase.from("debate_messages").insert({
        debate_id: debateId,
        round_number: 2,
        speaker_role: `participant_${participantIndex + 1}`,
        model_used: reply.modelUsed,
        content: reply.text,
      });

      return NextResponse.json({
        index: participantIndex,
        label: p.label,
        modelUsed: reply.modelUsed,
        text: reply.text,
      });
    }

    if (step === "summary") {
      const { framing, replies1, followUp, replies2 } = payload;
      const r1Text = (replies1 as Array<{ label: string; text: string }>)
        .map((r) => `- ${r.label} : ${r.text}`)
        .join("\n");
      const r2Text = (replies2 as Array<{ label: string; text: string }>)
        .map((r) => `- ${r.label} : ${r.text}`)
        .join("\n");

      const summary = await askGemini(
        `Sujet : ${topic}
Cadrage : ${framing}

Tour 1 :
${r1Text}

Relance :
${followUp}

Tour 2 :
${r2Text}

Rédige un rapport structuré en 3 parties :
1. Cartographie des positions et approches défendues
2. Points de friction majeurs et limites argumentatives
3. État du consensus et pistes d'approfondissement philosophique ou scientifique.`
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