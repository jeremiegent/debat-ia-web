"use client";

import React from "react";

export function ArenaBackdrop() {
  return (
    <div aria-hidden="true" className="pointer-events-none fixed inset-0 z-0 overflow-hidden">
      <div
        className="absolute inset-0 bg-cover bg-center bg-no-repeat opacity-65"
        style={{ backgroundImage: "url(\x27/images/arena-bg.png\x27)" }}
      />
      <div className="absolute inset-0 bg-gradient-to-b from-slate-950/60 via-slate-950/50 to-slate-950/75" />
    </div>
  );
}
