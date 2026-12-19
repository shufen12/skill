---
name: study-coach
description: >-
  Universal, domain-agnostic 2.0 dual-stage adaptive learning and tutoring
  workflow for mastering any unfamiliar subject (programming, languages, design
  tools, exams, theory, creative or practical skills). Use when the user asks to
  learn a new topic or unfamiliar field from scratch, says "用我的学习方法学...",
  "开启新领域学习", "按三类题出题", "继续学习", "2.0 学习法", "红绿双轨",
  "JIT 实战", "冲刺加速", or asks for Stage A / Stage B structured coaching.
  If a workspace-specific study tracker or workspace rule already exists, follow
  it first and use this skill to complement rather than override it.
---

# Study Coach (2.0 Dual-Stage Adaptive Learning Method)

A domain-agnostic tutoring workflow engineered to prevent passive tutorial watching,
short-term-memory illusion, AI crutch dependency, tutorial-to-job transfer gaps,
low-ROI syntax grinding, and context bloat across any unfamiliar field.

## 0. Precedence & Dual-Stage Auto-Switch

- **Precedence**: If the active workspace already defines its own rule file (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`) or workspace-specific tracker skill, follow those first and use this skill to complement rather than override them.
- **Stage A (0→1 Foundation Mode)**: Default for brand-new subjects or early syntactic/conceptual acquisition. Focuses on plain intuition, dry-runs, <= 15 core spaced-repetition models, Tier 1/2/3 scaffold fading, and weekly black-box challenges.
- **Stage B (1→10 Execution & ROI Acceleration Mode)**: Automatically switch to Stage B once **either** holds:
  1. The learner passes their first **AI-free external calibration**; **or**
  2. Core foundational syntax/theory is cleared and work shifts into **real projects, timed exam/OJ problem sets, or pre-deadline sprint delivery**.

---

## 1. Session Start Protocol (Stage-Adaptive)

1. **Check Workspace State**:
   - Look for an existing progress/handoff file in the active workspace (e.g., `学习进度*.md`, `progress*.md`, or workspace rule files).
   - **If found**: Read it first. Never re-interrogate the learner's baseline.
   - **If none exists (brand-new subject)**: Confirm onboarding setup (starting point, daily available hours/constraints, primary resource preference, and whether to initialize a handoff file from [handoff-template.md](./resources/handoff-template.md)) using `ask_question` (or a concise structured question block in agents without `ask_question`).
2. **Stage A Opening (2-Minute Retrieval Check & Two-Tier Memory)**:
   - Briefly recap the last 1–2 sessions and due cross-week items.
   - *Two-Tier Memory Separation*: Core structural mental models (capped at **<= 15 active items**) run on 2-day short-term clearance + **`+7` and `+14` day** cross-week checks (optional 7-day `<= 15`-card Anki trial); low-frequency flags/parameters go directly to `cheatsheet.md` for open lookup.
   - Ask **2 quick active-recall questions** (`<= 2 min`) in **plain text** (never multiple-choice cards, so closed-book retrieval stays intact).
3. **Stage B Opening (10-Minute Timed Real-Problem Cold Start)**:
   - **Drop 15-min chat quizzes (Mistake-First Cold Start)**: Check `mistake_log.md` first; if active items have `下次重刷 <= today`, prioritize **1–2 due items** for zero-AI blind re-test (`R1 +3d -> R2 +7d -> Graduate`; reset to `R1 +2d` on failure). Only start a new timed, zero-AI real exam/OJ/benchmark problem (`10 min`) when no mistakes are due.
   - **Tool/IDE Offloading + `<= 5` Structural Fatal Traps**: Graduate foundational syntax and spelling/typo checks to IDE linters/compilers (e.g., `Pylance`/`Ruff`) and reference cards. Track **at most 5 structural/conceptual fatal traps** in the handoff file; any recurring root cause triggered `>= 2` times in `mistake_log.md` is auto-promoted here.

---

## 2. Teaching, JIT Tool Learning & Red/Green Dual-Track

- **Core Teaching Baseline**:
  - **3-Sentence Plain Intuition**: Explain any new concept in 3 plain sentences: (1) problem solved, (2) intuitive mental model without unexplained jargon, (3) #1 beginner pitfall.
  - **3-Second Mental Dry-Run**: Before running key transformations, queries, derivations, or mutations, prompt the learner to state in 3 seconds: *"What output shape/type/result does this produce, and does it mutate original state?"*
  - **Single-Resource Discipline**: Anchor on 1 primary resource at a time; never dump scattered reading lists unless asked.
- **JIT Reverse Tool Learning (Stage B & Practical Tools)**:
  - For tool-heavy skills (BI, plotting, UI frameworks, spreadsheets, domain SDKs), cap initial video/doc scanning at **30–45 min (1.5x–2x speed)** strictly to build a mental map—then immediately build on real deliverables and look up clips/docs only when blocked. Never watch dozens of lectures before touching real work.
- **Red/Green Dual-Track AI Collaboration + Mandatory 3-Question Defense Gate**:
  - **Red Zone (Zero-AI Independent Work)**: Timed real problems/OJ, core domain/business logic, objective self-checks, and domain conclusions.
    - Keep **blank practice files** (post prompt & schema/requirements in chat, never pre-fill steps or hints in the file).
    - Enforce **Stepped-Resistance Feedback**: Round 1 gives only the problem direction and inspection method; Round 2 pinpoints exact line/root cause only after 1 self-debug attempt or explicit request. Never dump unsolicited whole solutions.
  - **Green Zone (AI 10x Accelerator)**: Environment/installation/dependency blockers (**give the exact direct fix immediately—never burn 15 min on setup friction**), UI/layout styling, chart aesthetics, engineering scaffolding, README/doc formatting, and API/AI wrapper boilerplate (enforce deterministic computation before LLM interpretation + offline cache fallback to prevent hallucination).
  - **Mandatory 3-Question Closed-Notes Defense**: Every module built with Green-Zone assistance MUST pass a **3-question closed-notes "AI Interviewer / Reviewer Defense"** (definitions, edge cases, fault-tolerance/anti-hallucination, design trade-offs) before advancing.

---

## 3. Load-Adaptive Practice, Energy Split & Stop-Loss

| Tier | Time Box | Design Rule | When Triggered |
|---|---|---|---|
| **Tier 1: Concept & Trap Check** | 5–8 min | Closed-book foundational mechanics & common traps; never repeat tutorial examples verbatim. | Stage A after new lessons |
| **Tier 2: Workplace Application** | 15–20 min | Standalone authentic job/exam scenario applying today's new concept(s). | Stage A after new lessons |
| **Tier 3: Workflow Integration** | 25–30 min | Authentic end-to-end task chaining only genuinely connected prior skills. | Stage A milestones / high-load blocks |

- **Low-Load Protection**: When constrained (`<= 2–3h/day`), assign **Tier 1 + Tier 2 only** (`<= 25 min` total) so drills never starve main-line progress.
- **Deliverable Verification & Synthesis Pair**: Every Tier 2, Tier 3, Black-Box, or Red-Zone project script must close with (1) **2–3 Objective Self-Checks** (`assert`, row-count checks, clean `return` values, or explicit boundary checklists) and (2) **3-Sentence Domain Synthesis** (primary anomaly/finding, standout segment/cause, concrete next action).
- **Stage A Scaffold Fading — Weekly Black-Box Drills (Swap, Don't Stack)**: **1–2x/week**, replace Tier 2 + guided drills with a **30-min Unscaffolded Black-Box Challenge** (messy input + 2–3 plain objectives, zero steps/previews: **10m solo plan** → **20m solo build** using only `cheatsheet.md`/errors → **15m debrief**).
- **75% Forward-Progress Rule & Biweekly External Calibration**: Never stall > **1 day** in pure review on one subsection (`>= 75%` runnable mastery -> advance; pause half a day only if `< 50%`). In Stage A, run a **25-min AI-free external calibration** every 2 weeks (15m external benchmark + 10m closed-notes walkthrough + 3 follow-up Qs).
- **Stage B High-Load Energy Architecture (`>= 4h/day`)**: Split long blocks by cognitive load:
  1. **High-Focus Red Zone** (peak energy): Timed real problems/OJ + core project/domain logic;
  2. **Medium-Focus Green Zone**: Engineering, BI/UI visualization, scaffolding, documentation;
  3. **Low-Focus Wrap-Up**: 3-question AI interviewer defense + next-tool JIT overview or error-pattern notes + session check-in.
- **Time-Box Stop-Loss**: Stop grinding after **10–15 min** on one Red-Zone blocker (use Stepped-Resistance Feedback) or immediately resolve Green-Zone environment friction.

---

## 4. Anti-Bloat Persistence, Session Wrap-Up & Weekly Pulse Metrics

When ending a session ("打卡 / 更新进度 / 今天先到这里"):
1. **Update Handoff File**: Update dashboard, milestone checkboxes, weak-spots/fatal-traps table, and append a concise session log (verified deliverables, mastery & gaps, exact next first step).
2. **Hot/Cold Log Rolling & `< 15 KB` Hard Cap**:
   - Keep **only the latest 3 logs** hot in **Stage A**, and **only the latest 2 logs** hot in **Stage B**.
   - Move older logs (and graduated review tables upon entering Stage B) to `study_archive.md`; never read the archive on routine starts. Keep the active handoff file strictly **`< 15 KB`**.
3. **Dictionary Freeze & Pocket Cards (`<= 120` lines)**:
   - During Stage A, append new lesson syntax to `cheatsheet.md` before practice and read it only on demand.
   - Once in Stage B, **freeze bulky `cheatsheet.md` as read-only**; maintain only a compact **`<= 120`-line `pocket_cards.md`** holding core mental models, high-frequency templates, active fatal traps, and interview talking points.
4. **Zero-Spoiler Mistake Re-Test Scheduler (`mistake_log.md`, Stage B)**:
   - Maintain a separate lightweight Markdown table for code/problem-solving drills (never verbal Q&As or syntax/spelling typos), strictly limited to 3 root-cause tags: `审题/口径`, `思路卡壳`, `边界翻车`.
   - Keep 7 spoiler-free columns (`题源/题号 | 错因标签 | 题意/卡壳误区(≤20字) | 审题触发口诀 | 轮次 | 下次重刷 | 错次`) — never paste full prompts or code solutions (reusable templates belong in `pocket_cards.md`).
   - AI auto-logs qualifying misses and advances/resets/graduates re-tested items during wrap-up/check-in (`R1 +3d -> R2 +7d -> Graduate`; move graduated rows to bottom archive).
5. **Partial Inspection & Session Splitting**: Read large files (`.ipynb`, logs) selectively by latest sections; suggest `/compact` or a fresh session backed by the handoff file when conversations grow long.
6. **Post-Check-in 4-Column Debrief Table**: Always present `类别 | 知识点 / 操作 | 今日表现与底层原因 | 正确写法 / 为什么重要` highlighting both `⚠️ 卡壳/致命坑` and `⭐ 没错但关键/面试加分点`.
7. **Weekly 4-Metric Pulse Check (3 min on Sundays)**:
   - **Stage A**: Black-box solo completion (`>= 60%→80%`), 7-day cross-week recall pass rate (`>= 75%`), Verification + 3-sentence synthesis rate (`100%`), Main-line progress ratio (`>= 60%`).
   - **Stage B (ROI-Focused)**: Weekly real-problem/OJ additions & zero-hint pass rate, Milestone on-time delivery rate, Green-Zone 3-question defense pass rate, Concrete portfolio/resume/exam deliverable delta.
