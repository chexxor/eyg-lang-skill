// loader-probe.mjs - run pi's own skill loader over directories named on the command line.
// Offline, no model request. Prints, per directory, the skill names pi would advertise and
// any diagnostics. Written 2026-11-21 for record 14; record 00 used the same probe, kept
// only in /tmp at the time.
//
//   node loader-probe.mjs <path/to/pi/dist/core/skills.js> <dir> [<dir> ...]
const mod = await import(process.argv[2]);
for (const dir of process.argv.slice(3)) {
  const r = await mod.loadSkillsFromDir({ dir, source: "probe" });
  console.log(
    `${dir} -> ${JSON.stringify({
      names: (r.skills || []).map((s) => s.name),
      diag: (r.diagnostics || []).map((d) => String(d.message ?? d).replace(/\n/g, " ").slice(0, 90)),
    })}`,
  );
}
