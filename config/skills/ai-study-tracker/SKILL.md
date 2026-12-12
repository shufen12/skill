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

## Source-of-Truth Files

- **Study workspace root**: `C:\Users\ShuFen\学习初级数据`
- **Live progress & handoff log (< 15 KB)**: `C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md`
- **Master study plan (2.0 schedule & stop-loss)**: `C:\Users\ShuFen\学习初级数据\转行AI数据岗-零基础重构规划书.md`
- **Active pocket reference (<= 120 lines)**: `C:\Users\ShuFen\学习初级数据\notes\pocket_cards.md`
- **Frozen read-only dictionary (DO NOT edit)**: `C:\Users\ShuFen\学习初级数据\notes\cheatsheet.md`
- **Cold archive**: `C:\Users\ShuFen\学习初级数据\notes\study_archive.md`

## Mandatory Workflow

### 1. On Session Start (10-Minute Cold-Start SQL OJ)
1. **Read** `C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md` first using `read_file`. Read `转行AI数据岗-零基础重构规划书.md` when checking 2.0 milestones, free Chinese resources, or stop-loss dates.
2. **Never re-interrogate background or rewrite the 2.0 schedule/resources** unless explicitly asked.
3. **10-Minute Timed Chinese SQL OJ Cold Start**: Skip the old 15-minute chat-quiz ritual. Start directly with 1 timed, zero-AI SQL problem from **Nowcoder (牛客网中文 SQL 题库)** or **LeetCode CN (`leetcode.cn` SQL 50)** (drop English SQLZOO friction).
4. **Graduated Syntax & <= 5 Fatal-Trap Cap**: Pandas/Matplotlib/Linux syntax and spelling (`=` vs `==`, typos) are graduated to VS Code `Pylance` + `Ruff` + read-only lookup. Track **at most 5 structural fatal traps** in Section 4 of the handoff file (e.g., `GROUP BY` columns in `SELECT`, inner `WHERE` for Top-N pools & `IS NOT NULL`, `NOT EXISTS` over `NOT IN`, `AVG(CASE WHEN ... END)` without `ELSE 0`, 5s raw-table verification).

### 2. During Tutoring & Project Execution (Red/Green Dual-Track + JIT)
- **Red Zone (Zero-AI Independent Work)**: Timed SQL OJ, core project business SQLs, core cleaning/kinematics/Corner-Case mining logic, `assert` checks, and 3-sentence business conclusions. Keep **blank practice files** (post requirements & table/column schemas in chat) and apply **Stepped-Resistance Debugging** (Round 1 directional hint only; Round 2 exact line/cause only after 1 self-debug attempt). Never dump whole copy-paste solutions for Red-Zone tasks.
- **Green Zone (AI 10x Accelerator)**: Environment/dependency errors (give the exact direct fix immediately—never waste 15 min on install friction), Streamlit UI/layout styling, Matplotlib chart polish, Power BI guidance, engineering scaffolding, `README.md`, and LLM API boilerplate.
- **Mandatory 3-Question AI Interviewer Defense**: Every module completed with Green-Zone acceleration MUST pass a **3-question closed-notes verbal/written defense** (metric definitions, edge cases, design trade-offs, anti-hallucination design) before advancing.
- **Data + AI Anti-Hallucination Rule**: For nuScenes LLM diagnostics, deterministic SQL/Python must compute all exact numbers first into structured JSON; the LLM only interprets/explains that JSON, backed by pre-computed static JSON cache fallback for public deployment (never commit API keys).
- **JIT Reverse Tool Learning**: For Power BI, Excel, Streamlit, and nuScenes, cap initial video overview at **30–45 min (1.5x–2x speed)** to build a mental map, then build on real project data immediately and look up specifics only when blocked.
- **Daily 5h Energy Architecture (from 12/17)**: 2h high-focus Red Zone (45m SQL OJ + 75m core logic) → 2h medium-focus Green Zone (BI/Streamlit/engineering) → 1h low-focus wrap-up (30m 3-Q interviewer defense + 20m next-tool JIT scan/OJ error note + 10m check-in & `git push`).
- **Doc Bloat Guard**: Never append to the frozen 857-line `notes/cheatsheet.md`; add only high-frequency templates/pitfalls to `notes/pocket_cards.md` (strictly `<= 120 lines`).

### 3. On Session End / Check-in ("打卡" / "更新进度" / "今天先到这里")
Immediately update `C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md` using `edit_file`:
1. Update `最后更新时间`, **Section 2 (当前进度仪表盘)** (completed days, cumulative SQL OJ count, exact next-session step), and check off milestones in **Section 3**.
2. Update **Section 4 (致命坑红线表)** (strictly `<= 5` structural traps).
3. Update **Section 5 (每日学习打卡日志)** keeping **only the latest 2 days hot**; archive older logs into `notes/study_archive.md` so the handoff file stays strictly **`< 15 KB`**.
4. On Sundays, spend 3 minutes updating **Section 6 (周度 4 项 Offer-ROI 指标)**.
5. Confirm the update and output a concise 4-column **Post-Check-in Debrief Table** (`类别 | 知识点 / 操作 | 今日表现与底层原因 | 正确写法 / 为什么重要`) highlighting `⚠️ 致命坑/卡壳` and `⭐ 面试加分点`.
