"use client";

import Link from "next/link";

export default function GuideClesPage() {
  return (
    <main className="min-h-screen bg-slate-950 text-slate-100 p-6 md:p-10">
      <div className="max-w-3xl mx-auto space-y-8">
        <header className="flex items-center justify-between border-b border-slate-800 pb-5">
          <div>
            <h1 className="text-2xl font-semibold">
              Guide pas à pas : obtenir ses clés API gratuites
            </h1>
            <p className="text-sm text-slate-400 mt-1">
              Aucune carte bancaire requise pour démarrer avec le niveau gratuit.
            </p>
          </div>
          <Link
            href="/"
            className="rounded-lg border border-slate-700 px-3.5 py-1.5 text-sm text-slate-200 hover:bg-slate-900 transition"
          >
            ← Retour à l&apos;arène
          </Link>
        </header>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-4">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-semibold text-indigo-300">
              1. Clé API Gemini (Chef d&apos;orchestre)
            </h2>
            <span className="text-xs px-2.5 py-1 rounded-full bg-indigo-950 text-indigo-300 border border-indigo-800/60">
              Google AI Studio
            </span>
          </div>
          <ol className="list-decimal list-inside space-y-2.5 text-sm text-slate-300 leading-relaxed">
            <li>
              Rends-toi sur{" "}
              <a
                href="https://aistudio.google.com/"
                target="_blank"
                rel="noopener noreferrer"
                className="text-indigo-400 underline hover:text-indigo-300"
              >
                aistudio.google.com
              </a>{" "}
              et connecte-toi avec ton compte Google.
            </li>
            <li>
              Dans le menu latéral gauche, clique sur <strong>Get API key</strong>{" "}
              (Obtenir une clé API).
            </li>
            <li>
              Clique sur <strong>Create API key</strong>, sélectionne un projet (ou
              crée-en un nouveau), puis copie la clé générée (elle commence souvent
              par <code className="text-amber-300">AIza...</code>).
            </li>
            <li>
              Colle cette clé dans le champ <strong>Clé Google AI Studio (Gemini)</strong>{" "}
              sur l&apos;écran principal et clique sur <strong>Enregistrer les clés</strong>.
            </li>
          </ol>
        </section>

        <section className="rounded-xl border border-slate-800 bg-slate-900 p-6 space-y-4">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-semibold text-emerald-300">
              2. Clé API OpenRouter (Participants multiples)
            </h2>
            <span className="text-xs px-2.5 py-1 rounded-full bg-emerald-950 text-emerald-300 border border-emerald-800/60">
              Modèles gratuits (:free)
            </span>
          </div>
          <ol className="list-decimal list-inside space-y-2.5 text-sm text-slate-300 leading-relaxed">
            <li>
              Rends-toi sur{" "}
              <a
                href="https://openrouter.ai/"
                target="_blank"
                rel="noopener noreferrer"
                className="text-emerald-400 underline hover:text-emerald-300"
              >
                openrouter.ai
              </a>{" "}
              et crée un compte gratuit (avec Google ou e-mail).
            </li>
            <li>
              Ouvre la section <strong>Keys</strong> (Clés API) dans ton espace
              personnel.
            </li>
            <li>
              Clique sur <strong>Create Key</strong>, donne-lui un nom (ex.{" "}
              <code className="text-slate-200">arene-debat</code>) et copie la clé (elle
              commence par <code className="text-amber-300">sk-or-v1-...</code>).
            </li>
            <li>
              Colle cette clé dans le champ <strong>Clé OpenRouter</strong> sur
              l&apos;écran principal et clique sur <strong>Enregistrer les clés</strong>.
            </li>
          </ol>
        </section>

        <div className="rounded-xl border border-amber-900/50 bg-amber-950/20 p-5 text-xs text-amber-200/90 space-y-1.5">
          <p className="font-semibold text-amber-300">Conseil pratique</p>
          <p>
            Les modèles gratuits peuvent parfois connaître des pics de charge ou des
            limites par minute : l&apos;orchestrateur applique automatiquement des délais
            d&apos;attente et des modèles de repli gratuits pour éviter qu&apos;un tour ne
            bloque tout le débat.
          </p>
        </div>
      </div>
    </main>
  );
}