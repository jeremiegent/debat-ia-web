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
          className="h-full w-full object-cover object-center opacity-80 brightness-110 contrast-110"
        />
      )}

      {imgFailed && (
        <svg
          className="h-full w-full opacity-60"
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 1440 900"
          preserveAspectRatio="xMidYMid slice"
        >
          <circle
            cx="720"
            cy="450"
            r="320"
            fill="none"
            stroke="rgba(56, 189, 248, 0.35)"
            strokeWidth="1.5"
            strokeDasharray="8 8"
          />
          <circle
            cx="720"
            cy="450"
            r="200"
            fill="none"
            stroke="rgba(129, 140, 248, 0.4)"
            strokeWidth="1.2"
          />
        </svg>
      )}

      {/* Voile léger pour garder la lisibilité des textes tout en laissant l'arène bien visible */}
      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/30 via-slate-950/45 to-slate-950/65" />
    </div>
  );
}