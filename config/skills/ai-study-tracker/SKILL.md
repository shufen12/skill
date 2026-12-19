---
name: ai-study-tracker
description: >-
  Manages cross-session continuity and the 2.0 Offer-ROI workflow for the user's
  2027 data/AD-data career transition study plan stored in
  C:\Users\ShuFen\学习初级数据. Use whenever the user says "开始 Day X",
  "继续学习", "今天学什么", "学习打卡", "更新进度", "复习前几天", or asks
  for tutoring/debugging on Python, Git, Linux, Pandas, Matplotlib, SQL, Power BI,
  Excel, Streamlit, nuScenes, LLM diagnostics, or Chinese SQL OJ practice.
---

# AI Data Career Study Tracker (2.0 Offer-ROI Edition)

This skill ensures every new conversation in `C:\Users\ShuFen\学习初级数据` picks up seamlessly under the **2.0 Offer-ROI Workflow** without repeating baseline interrogation, bloating context, or wasting hours on low-ROI syntax drills.

## Source-of-Truth Files (Hot / Warm / Cold 3-Tier Architecture)

- **Study workspace root**: `C:\Users\ShuFen\学习初级数据`
- **Hot tier (read on every session start — strictly thin)**:
  - Live progress & handoff log (`< 15 KB`, `<= 5` structural fatal traps): `C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md`
  - Mistake re-test scheduler (code drills only, zero code spoilers): `C:\Users\ShuFen\学习初级数据\notes\mistake_log.md`
- **Warm tier (on-demand domain reference KB — do NOT auto-load all on startup)**:
  - Domain KB Hub & Cross-Tool Mapping Matrix: `C:\Users\ShuFen\学习初级数据\notes\kb\_index.md`
  - 5 orthogonal domain sheets: `notes/kb/sql.md`, `notes/kb/pandas_python.md`, `notes/kb/bi_excel.md`, `notes/kb/business_metrics.md`, `notes/kb/ad_nuscenes.md`
  - Never double-maintain tool/code cheatsheets between workspace `notes/kb/` and personal `Obsidian Vault/02_知识库/` (workspace `notes/` is mounted read-through via Junction under `01_主线项目/学习初级数据/notes`; weekly Vault automation may perform one-way distillation of domain-agnostic mental models/principles into `02_知识库/` with `sources` pointing back to `01_主线项目/`).
- **Master study plan (2.0 schedule & stop-loss)**: `C:\Users\ShuFen\学习初级数据\转行AI数据岗-零基础重构规划书.md`
- **Cold archive (read-only)**: `C:\Users\ShuFen\学习初级数据\notes\study_archive.md`, `C:\Users\ShuFen\学习初级数据\notes\archive\cheatsheet_v1_legacy.md`

## Mandatory Workflow

### 1. On Session Start
1. **Read** `C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md` and `C:\Users\ShuFen\学习初级数据\notes\mistake_log.md` first using `read_file` to scan for active mistakes where `下次重刷 <= today`. Read `转行AI数据岗-零基础重构规划书.md` only when checking 2.0 milestones, free Chinese resources, or stop-loss dates.
2. **Never re-interrogate background or rewrite the 2.0 schedule/resources** unless explicitly asked.
3. **Graduated Syntax & <= 5 Fatal-Trap Cap**: Pandas/Matplotlib/Linux syntax and spelling (`=` vs `==`, typos) are graduated to VS Code `Pylance` + `Ruff` + on-demand `notes/kb/pandas_python.md`. Track **at most 5 structural fatal traps** in Section 4 of the handoff file; any recurring root cause triggered `>= 2` times in `notes/mistake_log.md` is auto-promoted into Section 4.

### 2. Daily 5h Pure Two-Segment Workflow + Double Check-in
- **Segment 1 · Pure New-Lesson / Project Block (hard cap `<= 3.0h`, zero SQL OJ switching)**:
  1. Jump straight into today's new tool JIT (cap video overview at **30–45 min at 1.5x–2x speed** to build a mental map, then build on real project data) or core project execution.
  2. In the final `~30m`, enforce **production-grade 3-line business conclusion audit** (zero flattery, `< 80/100` must rework) + **3-question closed-notes AI interviewer defense** (must include **1 open-ended business/attribution question**, e.g. anomaly triage order or metric trade-off).
  3. Execute a **lightweight "New-Lesson Micro Check-in"**: AI directly authors today's newly learned transferable principles / patterns / pitfalls into the matching `notes/kb/*.md` sheet (user spends `~1m` scanning to approve, never hand-formatting; do NOT touch the handoff file yet). Enforce hard stop at `3.0h`, then take a mandatory `20–30m` break.
- **Segment 2 · Pure SQL Block (`1.5–2.0h`)**:
  1. First zero-AI blind re-test **1–2 due mistakes** (`下次重刷 <= today`) from `notes/mistake_log.md` (`R1 +3d -> R2 +7d -> Graduate`; reset to `R1 +2d` on failure).
  2. Immediately complete today's **4 Chinese big-tech pure `SELECT` SQL OJ problems** from **Nowcoder (牛客网《SQL 大厂面试真题》)** or **LeetCode CN (`SQL 50`)**. **Hard gate**: refuse final daily check-in on regular study days unless all 4 pure `SELECT` problems are completed.
  3. Run the **5-Minute 2-Question KB Blitz** BEFORE final check-in: prioritize any due item in the handoff dashboard's `闪电战待复抽` slot, and fill the remainder by weighted sampling from `notes/kb/` focusing on **older domains untouched for `>= 3` days + cross-tool isomorphic concepts** (exclude today's already-tested lesson/SQL and exclude IDE-searchable syntax flags). Ask **2 plain-text closed-book rapid questions** (anti-example debugging / concept trade-off / business metric definition, 2–3 sentences each; NEVER use multiple-choice cards). On any miss, give 1-sentence core correction + exact `#anchor` link for a 30s glance, log to the dashboard's `闪电战待复抽` (`+3d`, cap `<= 3`, cleared on 1 clean pass; `>= 2` misses on same root cause auto-promote to Section 4 fatal traps).
  4. Execute final daily check-in (including AI authoring any genuinely new reusable SQL pattern into `notes/kb/sql.md`) and `git push`.

### 3. Red/Green Dual-Track AI Collaboration & Knowledge Base Quality Gates
- **Red Zone (Zero-AI Independent Work)**: Timed SQL OJ, core project business SQLs, core cleaning/kinematics/Corner-Case mining logic, `assert` checks, and 3-sentence business conclusions. Keep **blank practice files** (post requirements & table/column schemas in chat) and apply **Stepped-Resistance Debugging** (Round 1 directional hint only; Round 2 exact line/cause only after 1 self-debug attempt). Never dump whole copy-paste solutions for Red-Zone tasks.
- **Green Zone (AI 10x Accelerator)**: Environment/dependency errors (give the exact direct fix immediately), Streamlit UI/layout styling, Matplotlib chart polish, Power BI guidance, engineering scaffolding, `README.md`, and LLM API boilerplate.
- **Data + AI Anti-Hallucination Rule**: For nuScenes LLM diagnostics, deterministic SQL/Python must compute all exact numbers first into structured JSON; the LLM only interprets/explains that JSON, backed by pre-computed static JSON cache fallback for public deployment (never commit API keys).
- **Warm-Tier KB Quality Gates (replaces old 120-line hard cap)**:
  - Each `notes/kb/*.md` keeps a **2-tier layout**: top `~20–30` lines "3-minute quick scan" + structured detailed body (`underlying logic -> minimal runnable skeleton -> ❌ vs ✅ & boundary -> 🔗 cross-sheet relative Markdown links`).
  - **Three Exclusions**: (1) No mouse/UI click logs; (2) No full IDE-searchable API parameter dumps; (3) No per-question OJ solution dumps (single-problem misses go to `notes/mistake_log.md` without code; only reusable general patterns enter `notes/kb/sql.md`).
  - **400-Line Soft Refactor Reminder**: Never block writing or compress into unreadable walls of text; if any single `notes/kb/*.md` exceeds 400 lines, prompt a dedupe & reorganization pass.
  - **Point-to-Point Anchor Standard (Obsidian + GitHub + VS Code 100% compatible)**: Every `##`/`###`/`####` heading in `notes/kb/*.md` MUST use clean slug-safe concept names (Chinese + English keywords + `-` only; NO numbers, spaces, backticks, or punctuation; no duplicate headings per file). All cross-sheet and in-sheet links MUST use standard relative Markdown links with exact lowercase `#anchor` (`[text](./file.md#lowercase-anchor)`) for bidirectional concept-to-concept jumps.

### 4. On Final Daily Check-in ("总打卡" / "更新进度" / "今天先到这里")
Verify the daily 4-problem big-tech pure `SELECT` SQL gate first, then immediately update `C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md` using `edit_file`:
1. Update `最后更新时间`, **Section 2 (当前进度仪表盘)** (completed days, cumulative SQL OJ count, `闪电战待复抽` `+3d` queue capped at `<= 3`, exact next-session step), and check off milestones in **Section 3**.
2. Update **Section 4 (致命坑红线表)** (strictly `<= 5` structural traps).
3. Update **Section 5 (每日学习打卡日志)** keeping **only the latest 2 days hot**; archive older logs into `notes/study_archive.md` so the handoff file stays strictly **`< 15 KB`**.
4. Update `C:\Users\ShuFen\学习初级数据\notes\mistake_log.md`: log today's qualifying code-drill mistakes (`审题/口径`, `思路卡壳`, `边界翻车`, zero code spoilers), advance/reset/graduate re-tested items, and check for `>= 2` recurring root causes to promote into Section 4.
5. Incrementally author any newly distilled reusable SQL pattern/pitfall into `notes/kb/sql.md` (with cross-sheet links as needed).
6. On Sundays, spend 3 minutes updating **Section 6 (周度 4 项 Offer-ROI 指标)**.
7. Confirm the update and output a concise 4-column **Post-Check-in Debrief Table** (`类别 | 知识点 / 操作 | 今日表现与底层原因 | 正确写法 / 为什么重要`) highlighting `⚠️ 致命坑/卡壳` and `⭐ 面试加分点`.
