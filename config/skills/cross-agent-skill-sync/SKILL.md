---
name: cross-agent-skill-sync
description: >-
  2.0 closed-loop skill sync system with single source of truth in Obsidian
  Vault and automatic bidirectional sync across all installed AI agents
  (Antigravity, Claude Code, Codex, WorkBuddy, and ~/.agents). Combines
  PostToolUse auto-sync hooks, a 30-minute silent Windows fallback task,
  reverse adoption, conflict resolution by newest mtime with backup, deletion
  anti-resurrection via sync-state.json, and automatic Obsidian registry/index
  maintenance. Use whenever creating, editing, deleting, syncing, or auditing
  global skills across agents.
---

# Cross-Agent Skill Sync（2.0 全自动双向闭环体系）

确保个人全局 Skill 的**唯一权威源落在 Obsidian Vault**，无论你在 **Antigravity、Claude Code、Codex、WorkBuddy、OpenAgents（`~/.agents`）或 Obsidian/编辑器** 任意一端新建、修改或卸载技能，都能自动回流 Obsidian 并同步给全部其他 Agent 复用。

## 什么时候用

满足以下任一情形时启用（或由自动机制静默触发）：
1. 在任意 Agent 或编辑器中新建、修改了个人全局 Skill（Antigravity 与 Claude Code 改完即刻自动触发，无需手敲命令）；
2. 在 Codex / WorkBuddy / 市场中安装或手改了新技能，需要手动立即触发一次双向收编（不等 30 分钟计划任务兜底）；
3. 需彻底卸载某个跨端技能（`-DeleteSkill <name>`）或检查 5 端健康状态（`-All -VerifyOnly`）；
4. 排查某个 Skill 未被某个 Agent 发现、硬链接断链或 `CLAUDE.md` 漏登中文简介。

## 输入

- **运行模式**：
  - `-Auto`：双向自动闭环（删技能传播 + 5 端新技能反向收编 + 断链冲突裁决 + 幂等前向同步 + 更新台账）；
  - `-All`：全量检查与同步全部已纳管技能；
  - `-SkillName <kebab-case>`：仅处理单个技能（Hook 单技能提速路径）；
  - `-VerifyOnly`：仅只读体检 5 端硬链接/Junction 状态，不做任何修改；
  - `-DeleteSkill <kebab-case>`：显式卸载技能（备份后清理 Obsidian 与全 5 端）；
  - `-Quiet`：静默模式（供 Hook 与计划任务使用）。
- **忽略黑名单**：同目录 `sync-ignore.json`（默认排除 `.system`、`dialog-distill`、`grill-me`、`grilling`、`caveman`、`hindsight-coding-agent` 及 `copilot-*` / `.` 前缀）。

## 步骤

### 1. 自动化双保险架构（平时零手工操作）

1. **实时 `PostToolUse` Hook**：
   - **Antigravity**：`C:\Users\ShuFen\.gemini\config\hooks.json` 监听 `write_file|edit_file|mcp_agy-dart_fast_apply_edits`；
   - **Claude Code**：`C:\Users\ShuFen\.claude\settings.json` 监听 `Edit|Write|MultiEdit`；
   - 均调用 `scripts/skill-sync-hook.mjs`：若未触碰 6 处 `skills/` 目录则在约 20ms 内静默放行；命中技能目录时自动执行 `sync-skill.ps1 -Auto -Quiet`（并自动捕获异常 fail-open，不阻塞正常开发）。
2. **Windows 轻量兜底巡检**：
   - 计划任务 `CrossAgentSkillSync` 每 **30 分钟**通过 `wscript.exe` 无闪窗运行 `scripts/run-sync-hidden.vbs`，自动兜底手改 Obsidian（编辑器原子保存断链）以及 Codex / WorkBuddy / OpenAgents 中的新增或改动。

### 2. 手动按需执行（立即同步 / 体检 / 卸载）

```powershell
# 1) 全量双向检查与同步（新装或手改后立即生效）
pwsh -NoProfile -File "C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1" -All

# 2) 仅只读体检全部跨端技能与 HardLink/Junction 状态
pwsh -NoProfile -File "C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1" -All -VerifyOnly

# 3) 显式安全卸载某个技能（自动备份后清理 Obsidian 与全 5 端）
pwsh -NoProfile -File "C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1" -DeleteSkill <skill-name>
```

### 3. 双向裁决、防复活与台账分层机制

1. **反向收编（任意端 → Obsidian → 全 5 端）**：不在 `sync-ignore.json` 中、且 `SKILL.md` 具备标准 YAML `name` + `description` 的新技能目录，会自动复制进 Obsidian `skills/` 并广播到全部 5 个 Agent。
2. **断链冲突按新胜出 + 自动备份**：当 Antigravity 因原子保存导致硬链接断开且内容与 Obsidian 不一致时，比较 `LastWriteTimeUtc` 新者胜出；覆盖前必先备份旧文件至 `%LOCALAPPDATA%\cross-agent-skill-sync\backups\`，再重建 HardLink。
3. **删技能防复活（`sync-state.json`）**：运行态状态与日志隔离存放在 `%LOCALAPPDATA%\cross-agent-skill-sync\`（不污染 Vault）。若你从 Obsidian 删掉已纳管技能，脚本先备份 Antigravity 副本，再同步清理全 5 端残留，绝不复活。
4. **Obsidian 台账自动维护**：
   - 脚本自动将最新精确总数写入 `Obsidian Vault\index.md`（仅数字变化时写盘）；
   - 自动维护 `Obsidian Vault\skills\_registry.md`（仅状态变化时写盘，零刷新 mtime）；若 `_registry.md` 顶部出现 `[!WARNING] 待补 CLAUDE.md 第 8 节「现有技能」中文简介`，AI 应在对话中顺手补写一句中文简介。

## 输出

- **权威技能目录**：`C:\Users\ShuFen\Documents\Obsidian Vault\skills\<skill-name>\`
- **跨端链接形态**：Antigravity 为实体目录 + NTFS HardLink；ClaudeCode / Codex / WorkBuddy / OpenAgents 为 NTFS Directory Junction -> Obsidian
- **Vault 状态视图与台账**：`Obsidian Vault\skills\_registry.md` 与 `Obsidian Vault\index.md`
- **隔离运行态（不进 Vault）**：`%LOCALAPPDATA%\cross-agent-skill-sync\`（含 `sync-state.json`、`sync.log`、`backups\`）

## 坑

- **Antigravity Windows 跳过目录级 Junction**：`~/.gemini/config/skills/` 下若使用目录级 Junction，Antigravity 会静默跳过该技能；必须维持「实体目录 + 文件 HardLink」。
- **严禁对 Junction 使用 `Remove-Item -Recurse`**：必须先检 `ReparsePoint` 属性并调用 `[System.IO.Directory]::Delete($path, $false)` 仅解除联接，绝不误删 Obsidian 源文件。
- **新开会话才重新扫描生效**：全局技能目录变更通常在各 Agent **新开会话**时加载（现有长对话已缓存技能列表）。
- **勿将状态/日志写入 Vault**：`sync-state.json` 与 `sync.log` 若放进 `Obsidian Vault\skills\cross-agent-skill-sync\` 会被硬链接同步到全部 Agent 并频繁触发云同步，必须隔离在 `%LOCALAPPDATA%`。
- **单端专有技能勿删黑名单**：`grill-me` / `grilling` / `caveman` / `hindsight-coding-agent` / `copilot-*` / `.system` 已列入 `sync-ignore.json`，切勿移除以免把单端或内置插件技能广播污染全部 5 端。
