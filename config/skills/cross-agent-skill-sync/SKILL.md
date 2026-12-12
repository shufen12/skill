---
name: cross-agent-skill-sync
description: >-
  Single-source-of-truth workflow and PowerShell sync script for creating,
  updating, or repairing personal global skills in Obsidian Vault and deploying
  them to all installed AI agents (Antigravity, Claude Code, Codex, WorkBuddy,
  and ~/.agents). Handles the Windows Antigravity ReparsePoint pitfall by using
  real directories + NTFS HardLinks for Antigravity and NTFS Directory Junctions
  for other agents. Use whenever creating a new global skill, modifying an
  existing shared skill, syncing skills to Obsidian, or fixing skill discovery
  across agents.
---

# Cross-Agent Skill Sync（个人全局 Skill 单一权威源与多端同步）

确保本机所有个人全局 Skill **唯一权威源存放在 Obsidian Vault**，并自动同步至本机全部 AI Agent，消除多端拷贝漂移与 Windows Antigravity Junction 静默失效问题。

## 什么时候用

满足以下任一情形时必须执行本技能：
1. 新建任意个人全局 Skill；
2. 修改了 Obsidian Vault 中的共享 Skill（尤其是使用原子保存的编辑器后，需校验/修复 Antigravity 硬链接）；
3. 新增或重装了 AI Agent 客户端，需一键补齐跨端联接；
4. 排查某个 Skill 在 Antigravity 或其他 Agent 中未自动加载的原因。

## 输入

- **Skill 名称**（必填）：小写 `kebab-case`，例如 `google-ai-video-producer`（仅用小写字母、数字、连字符 `-`）。
- **操作模式**：同步单个技能（`-SkillName <name>`）、全量同步修复（`-All`）或仅体检（`-VerifyOnly`）。

## 步骤

### 1. 在 Obsidian Vault 写入唯一权威源

- 权威路径固定为：`c:\Users\ShuFen\Documents\Obsidian Vault\skills\<skill-name>\SKILL.md`（可选附 `scripts/`、`resources/`、`references/`）。
- **工具注意**：在 Obsidian Vault 内写入/修改文件时优先使用原生文件写入/编辑工具（避免部分 MCP 批量编辑工具在 Windows 下触发 `EPERM` 临时文件权限错误）。
- **Frontmatter 硬要求**（保证全部 Agent 解析器兼容）：顶部必须包含标准 YAML `name` 与 `description`（中英触发词并列，第三人称清晰说明触发场景）。
- **正文结构**：遵循 Obsidian Vault `CLAUDE.md` 第 8 节规范，涵盖「什么时候用 / 输入 / 步骤 / 输出 / 坑」。

### 2. 运行确定性同步脚本（禁止手敲易错命令）

在 PowerShell 中执行同步脚本：

```powershell
# 同步单个新建或修改后的技能
pwsh -NoProfile -File "C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1" -SkillName <skill-name>

# 全量同步并修复全部跨端技能（含历史技能与断链修复）
pwsh -NoProfile -File "C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1" -All

# 仅只读体检所有跨端技能的联接与硬链接 inode 状态
pwsh -NoProfile -File "C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1" -All -VerifyOnly
```

脚本自动执行的跨端适配策略：
- **Antigravity**（`C:\Users\ShuFen\.gemini\config\skills\<name>`）：建立**真实实体目录结构** + 递归创建 **NTFS 文件硬链接（HardLink）** 指向 Obsidian 权威文件（杜绝 Antigravity 在 Windows 上跳过目录级 Junction 的问题）。
- **Claude Code**（`C:\Users\ShuFen\.claude\skills\<name>`）：**NTFS 目录联接（Junction）** → Obsidian 权威目录。
- **Codex**（`C:\Users\ShuFen\.codex\skills\<name>`）：**NTFS 目录联接（Junction）** → Obsidian 权威目录。
- **WorkBuddy**（`C:\Users\ShuFen\.workbuddy\skills\<name>`）：**NTFS 目录联接（Junction）** → Obsidian 权威目录。
- **通用 `.agents` 标准**（`C:\Users\ShuFen\.agents\skills\<name>`）：**NTFS 目录联接（Junction）** → Obsidian 权威目录（供 Gemini CLI / OpenCode 等通用端使用；Antigravity 自动跳过该 Junction，不与 `.gemini/config/skills/` 重复）。

### 3. 同步 Obsidian Vault 技能台账

新建技能时，同步更新以下两处登记（仅更新清单与计数，不改动库内规则条款）：
1. `c:\Users\ShuFen\Documents\Obsidian Vault\index.md`：`skills/` 行的技能总数；
2. `c:\Users\ShuFen\Documents\Obsidian Vault\CLAUDE.md` 第 8 节末尾「现有技能」列表。

### 4. 核验并交付

- 确认脚本输出中每个已安装 Agent 端均为 `PASS` 且 Antigravity `HardLink` inode 校验通过；
- 告知用户权威源路径、已同步的 Agent 清单，并提醒「全局技能通常在**新开会话**时重新扫描生效」。

## 输出

- 权威技能目录：`c:\Users\ShuFen\Documents\Obsidian Vault\skills\<skill-name>\`
- 5 个 Agent 全局目录的实时同步联接与控制台体检报告
- 更新后的 Obsidian `index.md` 与 `CLAUDE.md` 技能清单

## 坑

- **Antigravity Windows 跳过目录级 Junction**：在 `~/.gemini/config/skills/` 下创建 NTFS Junction 后，文件虽可读但 Antigravity 启动扫描会静默跳过 `ReparsePoint` 目录导致技能不生效。必须使用「实体目录 + 文件 HardLink」。
- **严禁对 Junction 使用 `Remove-Item -Recurse`**：旧版 PowerShell 对 Junction 递归删除存在误删目标目录内容的风险；本技能脚本严格先检测 `ReparsePoint` 属性并调用 `[System.IO.Directory]::Delete($path, $false)` 仅解除联接本身，永不触碰 Obsidian 源文件。
- **原子保存导致 HardLink 断链**：部分编辑器保存文件时采用“写临时文件 → 重命名替换”，会给原路径分配新 inode 从而断开与 Antigravity 的硬链接。修改完 `SKILL.md` 后重跑一次 `sync-skill.ps1 -SkillName <name>`（或 `-All`）即可 1 秒重连修复。
- **沙箱受限命令工具权限不足**：创建全局用户目录下的 Junction/HardLink 须使用原生终端命令（`run_command`），不要用受限于工作区沙箱的辅助检查工具。
- **Obsidian 插件与非跨端旧技能**：`copilot-*`（Obsidian Copilot 插件自带技能）与无标准 YAML `name:`/`description:` frontmatter 的 `dialog-distill`，在 `-All` 模式下会自动跳过而不污染其他 Agent（确需同步可用 `-SkillName` 显式指定）。
