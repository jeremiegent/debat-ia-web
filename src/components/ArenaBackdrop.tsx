"use client";

import { useState } from "react";

export function ArenaBackdrop() {
  const [imgFailed, setImgFailed] = useState(false);

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 z-0 overflow-hidden bg-slate-950"
    >
      {!imgFailed && (
        <img
          src="/images/arena-bg.png"
          alt=""
          onError={() => setImgFailed(true)}
          className="h-full w-full object-cover object-center opacity-35 scale-105"
        />
      )}

      {/* Fond vectoriel d'arène IA en repli ou en superposition subtile */}
      <svg
        className={`h-full w-full ${imgFailed ? "opacity-45" : "opacity-20"}`}
        xmlns="http://www.w3.org/2000/svg"
        viewBox="0 0 1440 900"
        preserveAspectRatio="xMidYMid slice"
      >
        <defs>
          <pattern
            id="arena-grid-v2"
            width="64"
            height="64"
            patternUnits="userSpaceOnUse"
          >
            <path
              d="M 64 0 L 0 0 0 64"
              fill="none"
              stroke="rgba(99, 102, 241, 0.16)"
              strokeWidth="1"
            />
          </pattern>
        </defs>
        <rect width="1440" height="900" fill="url(#arena-grid-v2)" />
        <circle
          cx="720"
          cy="450"
          r="320"
          fill="none"
          stroke="rgba(56, 189, 248, 0.25)"
          strokeWidth="1.5"
          strokeDasharray="8 8"
        />
        <circle
          cx="720"
          cy="450"
          r="200"
          fill="none"
          stroke="rgba(129, 140, 248, 0.28)"
          strokeWidth="1.2"
        />
        <circle cx="720" cy="450" r="8" fill="#38bdf8" opacity="0.85" />
      </svg>

      {/* Lumières ambiantes */}
      <div className="absolute -top-32 left-1/4 h-96 w-96 rounded-full bg-indigo-600/15 blur-3xl" />
      <div className="absolute top-1/3 -right-24 h-[28rem] w-[28rem] rounded-full bg-cyan-500/10 blur-3xl" />

      {/* Voile sombre pour garder un contraste élevé sur l'UI */}
      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/75 via-slate-950/85 to-slate-950/95" />
    </div>
  );
}