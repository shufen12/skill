#!/usr/bin/env node
/**
 * PostToolUse hook for Antigravity and Claude Code.
 * Filters touched file paths in ~20ms; only triggers cross-agent sync
 * when a skills/ directory is modified, and always fails open (`{}`)
 * so normal coding turns are never delayed or broken.
 */
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const SYNC_SCRIPT = path.join(__dirname, "sync-skill.ps1");
const VAULT_SKILLS_ROOT = path.resolve(__dirname, "..", "..");
const IGNORE_FILE = path.resolve(__dirname, "..", "sync-ignore.json");
const PWSH_EXE = "C:\\Program Files\\PowerShell\\7\\pwsh.exe";

const home = os.homedir();
const SKILL_ROOTS = [
  VAULT_SKILLS_ROOT,
  path.join(home, ".gemini", "config", "skills"),
  path.join(home, ".claude", "skills"),
  path.join(home, ".codex", "skills"),
  path.join(home, ".workbuddy", "skills"),
  path.join(home, ".agents", "skills")
].map((p) => path.resolve(p).toLowerCase());

function readStdin(timeoutMs = 800) {
  return new Promise((resolve) => {
    let data = "";
    let settled = false;
    const onData = (c) => {
      data += c;
    };
    const done = () => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      process.stdin.off("data", onData);
      process.stdin.off("end", done);
      process.stdin.off("error", done);
      try {
        process.stdin.pause();
        process.stdin.unref?.();
      } catch {}
      resolve(data);
    };
    const timer = setTimeout(done, timeoutMs);
    timer.unref();
    process.stdin.setEncoding("utf8");
    process.stdin.on("data", onData);
    process.stdin.on("end", done);
    process.stdin.on("error", done);
  });
}

function loadIgnoreConfig() {
  const def = {
    exact: [".system", "dialog-distill", "grill-me", "grilling", "caveman", "hindsight-coding-agent"],
    prefixes: ["copilot-", "."]
  };
  try {
    if (!fs.existsSync(IGNORE_FILE)) return def;
    const raw = JSON.parse(fs.readFileSync(IGNORE_FILE, "utf8"));
    return {
      exact: Array.isArray(raw.ignoreExact) ? raw.ignoreExact.map((s) => String(s).toLowerCase()) : def.exact,
      prefixes: Array.isArray(raw.ignorePrefixes) ? raw.ignorePrefixes.map((s) => String(s).toLowerCase()) : def.prefixes
    };
  } catch {
    return def;
  }
}

function isIgnored(name, cfg) {
  const low = name.toLowerCase();
  if (cfg.exact.includes(low)) return true;
  return cfg.prefixes.some((p) => low.startsWith(p));
}

function extractPaths(payload) {
  const paths = [];
  const tcArgs = payload?.toolCall?.args;
  if (tcArgs && typeof tcArgs === "object") {
    for (const k of ["Path", "path", "TargetFile", "FilePath", "Destination"]) {
      if (typeof tcArgs[k] === "string" && tcArgs[k]) paths.push(tcArgs[k]);
    }
    if (Array.isArray(tcArgs.edits)) {
      for (const e of tcArgs.edits) {
        if (typeof e?.path === "string" && e.path) paths.push(e.path);
      }
    }
  }
  const ti = payload?.tool_input;
  if (ti && typeof ti === "object") {
    for (const k of ["file_path", "path", "target_file"]) {
      if (typeof ti[k] === "string" && ti[k]) paths.push(ti[k]);
    }
    if (Array.isArray(ti.edits)) {
      for (const e of ti.edits) {
        if (typeof e?.path === "string" && e.path) paths.push(e.path);
      }
    }
  }
  return paths;
}

function appendHookError(errMsg) {
  try {
    const localApp = process.env.LOCALAPPDATA || path.join(home, "AppData", "Local");
    const logDir = path.join(localApp, "cross-agent-skill-sync");
    fs.mkdirSync(logDir, { recursive: true });
    const ts = new Date().toISOString().replace(/\.\d{3}Z$/, "Z");
    fs.appendFileSync(path.join(logDir, "sync.log"), `[${ts}] [HOOK-ERR] ${errMsg}\n`, "utf8");
  } catch {}
}

async function main() {
  const raw = (await readStdin()).trim();
  if (!raw) {
    process.stdout.write("{}\n");
    return;
  }
  let payload;
  try {
    payload = JSON.parse(raw);
  } catch {
    process.stdout.write("{}\n");
    return;
  }

  const touched = extractPaths(payload);
  if (touched.length === 0) {
    process.stdout.write("{}\n");
    return;
  }

  const ignoreCfg = loadIgnoreConfig();
  const matchedSkills = new Set();
  let forceAll = false;

  for (const p of touched) {
    const norm = path.resolve(p).toLowerCase();
    for (const root of SKILL_ROOTS) {
      const prefix = root + path.sep;
      if (!norm.startsWith(prefix)) continue;
      const rel = norm.slice(prefix.length);
      if (!rel || rel === "_registry.md") continue;
      const firstSeg = rel.split(/[\\/]/)[0];
      if (!firstSeg) continue;
      if (rel === "cross-agent-skill-sync\\sync-ignore.json") {
        forceAll = true;
        continue;
      }
      if (isIgnored(firstSeg, ignoreCfg)) continue;
      matchedSkills.add(firstSeg);
    }
  }

  if (!forceAll && matchedSkills.size === 0) {
    process.stdout.write("{}\n");
    return;
  }

  const args = [
    "-NoProfile",
    "-NonInteractive",
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    SYNC_SCRIPT,
    "-Auto",
    "-Quiet"
  ];
  if (!forceAll && matchedSkills.size === 1) {
    args.push("-SkillName", Array.from(matchedSkills)[0]);
  }

  execFileSync(PWSH_EXE, args, {
    timeout: 15000,
    stdio: "ignore",
    windowsHide: true
  });

  process.stdout.write("{}\n");
}

main().catch((err) => {
  appendHookError(err?.message || String(err));
  process.stdout.write("{}\n");
});
