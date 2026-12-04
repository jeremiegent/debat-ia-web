import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";

export async function GET(req: Request) {
  try {
    const authHeader = req.headers.get("authorization");
    const token = authHeader?.replace(/^Bearer\s+/i, "").trim();
    if (!token) {
      return NextResponse.json(
        { error: "Non authentifi\u00e9." },
        { status: 401 }
      );
    }

    const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
    const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    if (!url || !anonKey) {
      return NextResponse.json(
        { error: "Configuration Supabase manquante." },
        { status: 500 }
      );
    }

    const supabase = createClient(url, anonKey, {
      global: { headers: { Authorization: `Bearer ${token}` } },
    });

    const {
      data: { user },
      error: userError,
    } = await supabase.auth.getUser();

    if (userError || !user) {
      return NextResponse.json({ error: "Session invalide." }, { status: 401 });
    }

    const { searchParams } = new URL(req.url);
    const domainId = searchParams.get("domainId")?.trim() || "";
    const subdomainId = searchParams.get("subdomainId")?.trim() || "";
    const modeFilter = searchParams.get("mode")?.trim() || "";
    const orchestratorFilter = searchParams.get("orchestrator")?.trim() || "";

    let query = supabase
      .from("debate_evaluations")
      .select(
        "id, debate_id, domain_id, subdomain_id, mode, orchestrator_model, participant_model, participant_label, persuasion_score, is_winner, judge_rationale, created_at"
      )
      .order("created_at", { ascending: false })
      .limit(2000);

    if (domainId && domainId !== "all") {
      query = query.eq("domain_id", domainId);
    }
    if (subdomainId && subdomainId !== "all") {
      query = query.eq("subdomain_id", subdomainId);
    }
    if (modeFilter === "debate" || modeFilter === "dialogue") {
      query = query.eq("mode", modeFilter);
    }
    if (orchestratorFilter && orchestratorFilter !== "all") {
      query = query.eq("orchestrator_model", orchestratorFilter);
    }

    const { data, error } = await query;

    if (error) {
      return NextResponse.json(
        {
          error: `Lecture des \u00e9valuations impossible : ${error.message}`,
        },
        { status: 500 }
      );
    }

    return NextResponse.json({ evaluations: data ?? [] });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Erreur serveur.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}