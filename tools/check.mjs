// Syntax-checks every source file by importing it (pure modules) or parsing it.
// Run: node tools/check.mjs
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

function walk(dir) {
  const out = [];
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (["node_modules", "dist", ".git"].includes(e.name)) continue;
      out.push(...walk(p));
    } else if (e.name.endsWith(".js") || e.name.endsWith(".mjs")) {
      out.push(p);
    }
  }
  return out;
}

let failed = 0;
for (const file of walk(root)) {
  try {
    execFileSync(process.execPath, ["--check", file], { stdio: "pipe" });
  } catch (err) {
    failed++;
    console.error(`✗ ${path.relative(root, file)}`);
    console.error(String(err.stderr || err.message).split("\n").slice(0, 3).join("\n"));
  }
}
if (failed === 0) console.log("✓ all source files parse cleanly");
process.exit(failed ? 1 : 0);
