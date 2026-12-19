---
name: vault-memory
description: >-
  Cross-workspace memory bank and personal knowledge lookup protocol backed by
  c:\Users\ShuFen\Documents\Obsidian Vault. Use when recalling or recording
  cross-session user preferences, project/environment context, or verified
  technical lessons in ai-memory/, when answering questions from the user's
  02_知识库/, or when the user explicitly asks to save/distill insights into the Vault.
---

# Vault Memory（跨工作区记忆库协议 · 适配 Vault v2.0）

**记忆库根目录**：`c:\Users\ShuFen\Documents\Obsidian Vault`

本技能将 Obsidian Vault 分为两个严格隔离的区：
1. **`ai-memory/`（AI 独立记忆区）**：跨工作区可读取、可直接增量写入。
2. **`00_收件箱/`、`01_主线项目/`、`02_知识库/`、`03_资料库/`（核心知识库）**：跨工作区默认**只读**；仅用户明确要求沉淀时才按 `CLAUDE.md`（v2.0）写入。

---

## 一、读取流程

### 1. 查跨会话工作记忆（背景 / 偏好 / 项目上下文 / 踩坑）
按需读取（只读相关热层文件，不全盘扫库）：
- `c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\_index.md`
- `c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\profile.md`
- `c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\preferences.md`
- `c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\projects.md`
- `c:\Users\ShuFen\Documents\Obsidian Vault\ai-memory\lessons.md`

> **冷热读取边界**：以上 5 个文件为热层（按需读取）；`ai-memory/archive/` 为冷归档层，日常新会话**默认不读取**，仅当热层指针提示或用户点名回溯历史时按需查阅。

### 2. 查个人知识库（概念、速查、已整理笔记）
严格遵循库内 `CLAUDE.md`（v2.0）第 3 节（问答模式）：
1. 先读 `c:\Users\ShuFen\Documents\Obsidian Vault\02_知识库\_index.md` 定位候选条目。
2. 再读目标 `02_知识库/<条目>.md` 的「摘要」「要点/正文」「我的备注/判断」。
3. 不够时按 `sources` 路径仅读取 `03_资料库/` 或 `01_主线项目/` 对应段落。
4. 库内没有就直说「知识库里没有」，禁止拿模型常识冒充库内知识。

---

## 二、写入边界（分级权限）

### 1. `ai-memory/`（可直接增量写入）
**准入条件（必须同时满足）**：
- 跨会话仍有效：长期用户偏好、稳定环境/项目上下文、已验证的非显然踩坑与解法；
- 不是一次性流水账或临时调试输出；
- 不与 `ai-study-tracker`（`C:\Users\ShuFen\学习初级数据\AI学习进度与跨会话交接.md`）重复记录每日学习打卡与错题。

**操作规范**：
- 使用原生 `edit_file` / `write_file` 精确更新对应文件（尽量合并覆盖旧条目，避免同义膨胀）。
- 当热层文件超限（>150 行或 >8 KB）、项目终结/搁置超 60 天，或用户阶段/偏好发生结构性变更时，按 `ai-memory/_index.md` 将旧条目剪切归档至 `ai-memory/archive/`，并在原热文件文末保留 1 行冷归档指针。
- **每次写入后，必须在当轮回复末尾简短告知用户记录了什么、写进了哪个文件。**

### 2. `00_收件箱/`、`01_主线项目/`、`02_知识库/`、`03_资料库/`（默认只读，点名才写）
只有用户明确表示「记进知识库 / 丢进收件箱 / 存进资料库」时才写入，且**动笔前必须先读取 `c:\Users\ShuFen\Documents\Obsidian Vault\CLAUDE.md`**：
- **绝不改 `03_资料库/` 原文**（只可按需放新文件或补 frontmatter）；
- **绝不代写 `02_知识库/` 条目的个人立场/备注**（无则留空，不硬凑）；
- **严禁递归删除 `01_主线项目/*/notes` 挂载目录**（NTFS Junction，直连外部工作区）；
- 在该 Vault 中若使用 `agy-dart_fast` 遇 `EPERM` 临时文件报错，改用原生 `edit_file` / `write_file`。
