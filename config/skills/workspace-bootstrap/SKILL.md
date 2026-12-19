---
name: workspace-bootstrap
description: >-
  Standardized cold-start initialization for any new project or workspace with
  cross-session memory, Hot/Warm/Cold archiving, and global Obsidian
  ai-memory/ registration. Use when the user starts a new project/workspace
  from scratch, or asks to "初始化新项目", "建跨会话记忆", "做好冷热归档",
  "登记到 Obsidian ai-memory", "建立交接单", or "bootstrap workspace".
---

# Workspace Bootstrap（新项目冷启动与跨会话记忆建档）

For turning a brand-new project folder or initiative into an immediately
resumable workspace—without overwriting existing files, bloating context,
violating Obsidian Vault isolation, or derailing higher-priority P0 tracks.

## Phase 1: Read-Only Reconnaissance (Inspect Before Asking)

1. **Read Global Hot Memory Only**:
   - Read `c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\_index.md`,
     `profile.md`, `preferences.md`, and `projects.md`.
   - **NEVER auto-read `ai-memory/archive/`** (Cold) unless a hot-file pointer
     or explicit user request points there.
2. **Inspect Target Workspace**:
   - List top-level files in the active project directory to detect existing
     `AGENTS.md`, `GEMINI.md`, READMEs, handoff docs, or `notes/`. Never
     blindly overwrite existing setup; merge or extend instead.
3. **Check Main-Line Priority Conflicts**:
   - Compare the new project against active P0 tracks in `projects.md` (e.g.,
     job-prep or graduation deadlines). Flag schedule/energy conflicts candidly
     before creating schedules.

## Phase 2: Confirm Missing Conditions (`ask_question`)

Never guess user constraints, resource limits, or background facts. Before
writing any file, use `ask_question` (recommended option first) to confirm:

1. **Project Mode & Priority**:
   - **Mode A (学习 / 研究型)**: Structured skill building or research track
     (note whether to pair ongoing sessions with `study-coach`).
   - **Mode B (代码 / 工程开发型)**: Software, tool, pipeline, or portfolio
     build focusing on architecture decisions (ADR), branches, and milestones.
   - **Mode C (轻量兴趣 / 副线型)**: Low-load side track with strict weekly
     hour caps so P0 main lines remain protected.
2. **Persistence Scope**:
   - Dual-layer sync (update Obsidian `ai-memory/` + build local 3-tier files),
     local workspace 3-tier only, or global `ai-memory/` registration only.
3. **Domain Baseline, Red Lines & Resource Boundaries**:
   - Starting point, target scope/capital/constraints, banned pitfalls, and
     language/free-resource boundaries.

## Phase 3: Dual-Layer File Creation & Hard Guardrails

### 1. Global Layer (`c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\`)
- **Tooling Rule**: Inside `Obsidian Vault`, **always use native `write_file`
  and `edit_file`** (avoid `apply_edits` Windows `EPERM` lock errors).
- **Strict Isolation**: **ONLY write inside `ai-memory/`**. **NEVER touch
  `00_收件箱/`, `01_主线项目/`, `02_知识库/`, `03_资料库/`, `CLAUDE.md`, `AGENTS.md`, or `index.md`**
  unless separately and explicitly requested under `CLAUDE.md`.
- **No Log Duplication**: Register project entry points, positioning, and
  constraints in `projects.md` (and stable cross-workspace background in
  `profile.md` / `preferences.md` if genuinely reusable). Never copy daily
  checklists or per-session logs into `ai-memory/`.
- **Global Hot/Cold Budget Check**: Check `ai-memory/` hot files against the
  `150 lines / 8 KB` budget and check `projects.md` for projects completed or
  inactive `> 60 days`. Migrate stale records to `ai-memory/archive/` with a
  1-line pointer in the source hot file and an entry in `archive/_README.md`.

### 2. Local Workspace 3-Tier Layer (Use `./resources/` Templates)
Create or merge cleanly using templates in `./resources/`:
- **Auto-Boot Rule (`AGENTS.md`, strictly `< 3 KB`, max cap `24,000 bytes`)**:
  Read [agents-template.md](./resources/agents-template.md). Enforce:
  1. Read **Hot handoff only** on session start;
  2. **NEVER auto-read Cold archive** on routine starts;
  3. Read **Warm cheatsheet** on demand only;
  4. Enforce priority guardrails, domain red lines, and session-end rolling.
- **Hot Layer (`<项目/领域>交接单.md`)**: Select Mode A, B, or C from
  [handoff-templates.md](./resources/handoff-templates.md). Must include:
  Baseline Card (no re-interrogation), Live Dashboard with exact next start
  action, Milestones, Core Red Lines / ADR Summary (`<= 10–15` items), and
  Recent Session Logs (**keep latest 3 entries only**).
- **Warm Layer (`notes/cheatsheet.md`) & Cold Layer (`notes/<domain>_archive.md`
  or `notes/archive.md`)**: Instantiate from
  [warm-cold-templates.md](./resources/warm-cold-templates.md). Cold archive
  starts clean with rules + templates—**never fabricate fake history**.

## Phase 4: Verification & Mandatory Disclosure

1. Verify every created/edited file exists, `AGENTS.md` is `< 3 KB` (well
   below `24,000 bytes`), and every hot file in `ai-memory/` stays `<= 150`
   lines / `<= 8 KB`.
2. Confirm no files in `Obsidian Vault` outside `ai-memory/` were modified.
3. End your reply with the mandatory `vault-memory` write disclosure stating
   exactly what was recorded and which files were created/updated (with
   clickable `file:///` links).

## Phase 5: Ongoing Hot/Cold Rolling Protocol

At every session wrap-up ("打卡 / 更新进度 / 记录一下 / 阶段总结"):
1. Update the local Hot handoff dashboard, milestone checks, and active red
   lines/decisions.
2. Keep **only the latest 3 session logs** in the Hot handoff; cut older logs
   verbatim into the local Cold archive.
3. Move falsified hypotheses, rejected strategies, or deprecated ADRs into the
   Cold archive's "Retired / Falsified" section so future sessions never repeat
   dead ends.
