"use client";

export function ArenaBackdrop() {
  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 z-0 overflow-hidden bg-slate-950"
    >
      {/* Lumières ambiantes douces */}
      <div className="absolute -top-32 left-1/4 h-96 w-96 rounded-full bg-indigo-600/15 blur-3xl animate-pulse" />
      <div className="absolute top-1/3 -right-24 h-[28rem] w-[28rem] rounded-full bg-cyan-500/10 blur-3xl" />
      <div className="absolute -bottom-32 left-1/3 h-96 w-96 rounded-full bg-emerald-500/10 blur-3xl" />

      {/* Motif vectoriel d'arène circulaire, grille et nœuds IA */}
      <svg
        className="h-full w-full opacity-35"
        xmlns="http://www.w3.org/2000/svg"
        viewBox="0 0 1440 900"
        preserveAspectRatio="xMidYMid slice"
      >
        <defs>
          <pattern
            id="arena-grid"
            width="60"
            height="60"
            patternUnits="userSpaceOnUse"
          >
            <path
              d="M 60 0 L 0 0 0 60"
              fill="none"
              stroke="rgba(99, 102, 241, 0.14)"
              strokeWidth="1"
            />
          </pattern>
          <radialGradient id="arena-glow" cx="50%" cy="50%" r="50%">
            <stop offset="0%" stopColor="rgba(56, 189, 248, 0.18)" />
            <stop offset="65%" stopColor="rgba(99, 102, 241, 0.06)" />
            <stop offset="100%" stopColor="rgba(2, 6, 23, 0)" />
          </radialGradient>
        </defs>

        <rect width="1440" height="900" fill="url(#arena-grid)" />
        <circle cx="720" cy="450" r="420" fill="url(#arena-glow)" />

        {/* Anneaux concentriques de l'arène */}
        <circle
          cx="720"
          cy="450"
          r="330"
          fill="none"
          stroke="rgba(56, 189, 248, 0.22)"
          strokeWidth="1.5"
          strokeDasharray="8 8"
        />
        <circle
          cx="720"
          cy="450"
          r="220"
          fill="none"
          stroke="rgba(129, 140, 248, 0.25)"
          strokeWidth="1.2"
        />
        <circle
          cx="720"
          cy="450"
          r="110"
          fill="none"
          stroke="rgba(52, 211, 153, 0.22)"
          strokeWidth="1"
          strokeDasharray="4 6"
        />

        {/* Connexions d'échange entre nœuds IA autour de l'arène */}
        <g stroke="rgba(129, 140, 248, 0.24)" strokeWidth="1.2">
          <line x1="720" y1="120" x2="1006" y2="285" />
          <line x1="1006" y1="285" x2="1006" y2="615" />
          <line x1="1006" y1="615" x2="720" y2="780" />
          <line x1="720" y1="780" x2="434" y2="615" />
          <line x1="434" y1="615" x2="434" y2="285" />
          <line x1="434" y1="285" x2="720" y2="120" />
          <line x1="720" y1="120" x2="720" y2="450" strokeDasharray="3 5" />
          <line x1="434" y1="285" x2="720" y2="450" strokeDasharray="3 5" />
          <line x1="1006" y1="285" x2="720" y2="450" strokeDasharray="3 5" />
          <line x1="434" y1="615" x2="720" y2="450" strokeDasharray="3 5" />
          <line x1="1006" y1="615" x2="720" y2="450" strokeDasharray="3 5" />
        </g>

        {/* Nœuds IA périphériques */}
        <g>
          <circle cx="720" cy="120" r="7" fill="#38bdf8" opacity="0.8" />
          <circle cx="1006" cy="285" r="7" fill="#818cf8" opacity="0.8" />
          <circle cx="1006" cy="615" r="7" fill="#34d399" opacity="0.8" />
          <circle cx="720" cy="780" r="7" fill="#38bdf8" opacity="0.8" />
          <circle cx="434" cy="615" r="7" fill="#818cf8" opacity="0.8" />
          <circle cx="434" cy="285" r="7" fill="#34d399" opacity="0.8" />
          {/* Nœud central : Orchestrateur / Synthèse */}
          <circle cx="720" cy="450" r="10" fill="#a5b4fc" opacity="0.9" />
          <circle
            cx="720"
            cy="450"
            r="18"
            fill="none"
            stroke="rgba(165, 180, 252, 0.45)"
            strokeWidth="1.5"
          />
        </g>
      </svg>

      {/* Voile sombre de lisibilité */}
      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/75 via-slate-950/85 to-slate-950/90" />
    </div>
  );
}