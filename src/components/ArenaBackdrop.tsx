"use client";

export function ArenaBackdrop() {
  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 z-0 overflow-hidden bg-slate-950"
    >
      {/* Image d'arène high-tech (place le fichier dans public/images/arena-bg.png) */}
      <img
        src="/images/arena-bg.png"
        alt=""
        className="h-full w-full object-cover object-center opacity-30 scale-105"
      />

      {/* Lumières ambiantes subtiles */}
      <div className="absolute -top-32 left-1/4 h-96 w-96 rounded-full bg-indigo-600/15 blur-3xl" />
      <div className="absolute top-1/3 -right-24 h-[28rem] w-[28rem] rounded-full bg-cyan-500/10 blur-3xl" />

      {/* Voile sombre pour préserver la lisibilité de l'interface */}
      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/75 via-slate-950/85 to-slate-950/95" />
    </div>
  );
}