[CmdletBinding()]
param(
    [string]$SkillName,
    [switch]$All,
    [switch]$Auto,
    [switch]$VerifyOnly,
    [string]$DeleteSkill,
    [switch]$Quiet
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$VaultRoot = 'C:\Users\ShuFen\Documents\Obsidian Vault'
$VaultSkillsRoot = Join-Path $VaultRoot 'skills'
$VaultIndexFile = Join-Path $VaultRoot 'index.md'
$VaultClaudeFile = Join-Path $VaultRoot 'CLAUDE.md'
$RegistryFile = Join-Path $VaultSkillsRoot '_registry.md'
$IgnoreFile = Join-Path $VaultSkillsRoot 'cross-agent-skill-sync\sync-ignore.json'

$AgySkillsRoot = 'C:\Users\ShuFen\.gemini\config\skills'
$JunctionRoots = @(
    @{ Agent = 'ClaudeCode'; Path = 'C:\Users\ShuFen\.claude\skills' },
    @{ Agent = 'Codex';      Path = 'C:\Users\ShuFen\.codex\skills' },
    @{ Agent = 'WorkBuddy';  Path = 'C:\Users\ShuFen\.workbuddy\skills' },
    @{ Agent = 'OpenAgents'; Path = 'C:\Users\ShuFen\.agents\skills' }
)

$LocalAppData = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $env:USERPROFILE 'AppData\Local' }
$StateRoot = Join-Path $LocalAppData 'cross-agent-skill-sync'
$BackupRoot = Join-Path $StateRoot 'backups'
$StateFile = Join-Path $StateRoot 'sync-state.json'
$LogFile = Join-Path $StateRoot 'sync.log'
$LockFile = Join-Path $StateRoot 'sync.lock'
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

if (-not (Test-Path -LiteralPath $StateRoot)) { New-Item -ItemType Directory -Path $StateRoot -Force | Out-Null }
if (-not (Test-Path -LiteralPath $BackupRoot)) { New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null }

$script:LogBuffer = [System.Collections.Generic.List[string]]::new()

function Write-SyncLog {
    param([string]$Message)
    $ts = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
    $line = "[$ts] $Message"
    $script:LogBuffer.Add($line)
    if (-not $Quiet) {
        Write-Verbose $line
    }
}

function Flush-SyncLog {
    if ($script:LogBuffer.Count -eq 0) { return }
    $existing = @()
    if (Test-Path -LiteralPath $LogFile) {
        $existing = @([System.IO.File]::ReadAllLines($LogFile, $Utf8NoBom))
    }
    $combined = @($existing + $script:LogBuffer.ToArray())
    if ($combined.Count -gt 300) {
        $combined = @($combined[($combined.Count - 200)..($combined.Count - 1)])
    }
    [System.IO.File]::WriteAllLines($LogFile, [string[]]$combined, $Utf8NoBom)
    $script:LogBuffer.Clear()
}

function Acquire-SyncLock {
    for ($i = 0; $i -lt 15; $i++) {
        try {
            $fs = [System.IO.File]::Open($LockFile, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
            try {
                $bytes = $Utf8NoBom.GetBytes("pid=$PID time=$([DateTime]::UtcNow.ToString('o'))`n")
                $fs.Write($bytes, 0, $bytes.Length)
            } finally {
                $fs.Dispose()
            }
            return
        } catch {
            if (Test-Path -LiteralPath $LockFile) {
                try {
                    $lockItem = Get-Item -LiteralPath $LockFile -Force
                    $ageSec = ([DateTime]::UtcNow - $lockItem.LastWriteTimeUtc).TotalSeconds
                    if ($ageSec -gt 60) {
                        Remove-Item -LiteralPath $LockFile -Force -ErrorAction SilentlyContinue
                        continue
                    }
                } catch {}
            }
            Start-Sleep -Milliseconds 200
        }
    }
    throw "Timed out waiting for sync lock: $LockFile"
}

function Release-SyncLock {
    if (Test-Path -LiteralPath $LockFile) {
        Remove-Item -LiteralPath $LockFile -Force -ErrorAction SilentlyContinue
    }
}

$script:IgnoreExact = @('.system', 'dialog-distill', 'grill-me', 'grilling', 'caveman', 'hindsight-coding-agent')
$script:IgnorePrefixes = @('copilot-', '.')
if (Test-Path -LiteralPath $IgnoreFile) {
    $ignoreCfg = [System.IO.File]::ReadAllText($IgnoreFile, $Utf8NoBom) | ConvertFrom-Json
    if ($null -ne $ignoreCfg.PSObject.Properties['ignoreExact']) {
        $script:IgnoreExact = @($ignoreCfg.ignoreExact | ForEach-Object { [string]$_ })
    }
    if ($null -ne $ignoreCfg.PSObject.Properties['ignorePrefixes']) {
        $script:IgnorePrefixes = @($ignoreCfg.ignorePrefixes | ForEach-Object { [string]$_ })
    }
}

function Test-IsIgnored {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return $true }
    foreach ($ex in $script:IgnoreExact) {
        if ($Name.Equals($ex, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    foreach ($pfx in $script:IgnorePrefixes) {
        if ($Name.StartsWith($pfx, [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Test-CrossAgentFrontmatter {
    param([string]$SkillFile)
    if (-not (Test-Path -LiteralPath $SkillFile)) { return $false }
    $raw = [System.IO.File]::ReadAllText($SkillFile, $Utf8NoBom)
    if ($raw -notmatch '(?ms)^---\r?\n(.*?)\r?\n---') { return $false }
    $fm = $Matches[1]
    return ($fm -match '(?m)^name:\s*\S+') -and ($fm -match '(?m)^description:\s*\S+')
}

function Remove-PathSafely {
    param([string]$TargetPath)
    if (-not (Test-Path -LiteralPath $TargetPath)) { return }
    $item = Get-Item -LiteralPath $TargetPath -Force
    if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        if ($item.PSIsContainer) {
            [System.IO.Directory]::Delete($TargetPath, $false)
        } else {
            [System.IO.File]::Delete($TargetPath)
        }
    } elseif ($item.PSIsContainer) {
        Remove-Item -LiteralPath $TargetPath -Recurse -Force
    } else {
        Remove-Item -LiteralPath $TargetPath -Force
    }
}

function Backup-Path {
    param(
        [string]$SourcePath,
        [string]$Label
    )
    if (-not (Test-Path -LiteralPath $SourcePath)) { return }
    $safeLabel = ($Label -replace '[^a-zA-Z0-9_.-]', '_')
    $stamp = [DateTime]::Now.ToString('yyyyMMdd-HHmmssfff')
    $destDir = Join-Path $BackupRoot "${stamp}_${safeLabel}"
    New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    $item = Get-Item -LiteralPath $SourcePath -Force
    $destTarget = Join-Path $destDir $item.Name
    if ($item.PSIsContainer) {
        Copy-Item -LiteralPath $SourcePath -Destination $destTarget -Recurse -Force
    } else {
        Copy-Item -LiteralPath $SourcePath -Destination $destTarget -Force
    }
    # Prune old backups beyond 40 entries
    $allBackups = @(Get-ChildItem -LiteralPath $BackupRoot -Directory | Sort-Object CreationTimeUtc)
    if ($allBackups.Count -gt 40) {
        $toRemove = @($allBackups[0..($allBackups.Count - 41)])
        foreach ($old in $toRemove) {
            Remove-Item -LiteralPath $old.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Get-ManagedFiles {
    param([string]$DirPath)
    if (-not (Test-Path -LiteralPath $DirPath)) { return @() }
    $rootLen = $DirPath.TrimEnd('\').Length
    $files = @(Get-ChildItem -LiteralPath $DirPath -Recurse -Force -File | Where-Object {
        $_.FullName -notmatch '\\\.git(\\|$)' -and $_.Name -notlike '~$*' -and $_.Name -notlike '*.tmp'
    })
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($rootLen).TrimStart('\')
        $list.Add([PSCustomObject]@{
            RelPath = $rel
            RelKey  = $rel.ToLowerInvariant()
            File    = $f
        })
    }
    return @($list.ToArray())
}

function Test-SameHardLink {
    param([string]$FileA, [string]$FileB)
    if (-not (Test-Path -LiteralPath $FileA) -or -not (Test-Path -LiteralPath $FileB)) {
        return $false
    }
    $lines = & fsutil hardlink list $FileA 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $lines) { return $false }
    $normB = [System.IO.Path]::GetFullPath($FileB).Substring(2).ToLowerInvariant()
    foreach ($line in $lines) {
        if ($line.Trim().ToLowerInvariant() -eq $normB) { return $true }
    }
    return $false
}

function Get-NormFullPath {
    param([string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue).TrimEnd('\').ToLowerInvariant()
}

function Load-SyncState {
    $managed = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $statuses = @{}
    $lastSyncUtc = [DateTime]::MinValue
    $loaded = $false

    if (Test-Path -LiteralPath $StateFile) {
        try {
            $raw = [System.IO.File]::ReadAllText($StateFile, $Utf8NoBom) | ConvertFrom-Json
            if ($null -ne $raw.PSObject.Properties['managedSkills']) {
                foreach ($s in @($raw.managedSkills)) {
                    $sv = [string]$s
                    if (-not [string]::IsNullOrWhiteSpace($sv)) { [void]$managed.Add($sv) }
                }
            }
            if ($null -ne $raw.PSObject.Properties['lastSyncUtc'] -and -not [string]::IsNullOrWhiteSpace([string]$raw.lastSyncUtc)) {
                $lastSyncUtc = [DateTime]::Parse([string]$raw.lastSyncUtc, $null, [System.Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
            }
            if ($null -ne $raw.PSObject.Properties['skillStatuses'] -and $null -ne $raw.skillStatuses) {
                foreach ($prop in $raw.skillStatuses.PSObject.Properties) {
                    $statuses[$prop.Name] = $prop.Value
                }
            }
            $loaded = $true
        } catch {
            $loaded = $false
        }
    }

    if (-not $loaded) {
        foreach ($d in @(Get-ChildItem -LiteralPath $VaultSkillsRoot -Directory)) {
            if (Test-IsIgnored -Name $d.Name) { continue }
            if (Test-CrossAgentFrontmatter -SkillFile (Join-Path $d.FullName 'SKILL.md')) {
                [void]$managed.Add($d.Name)
            }
        }
    }

    return [PSCustomObject]@{
        Managed     = $managed
        Statuses    = $statuses
        LastSyncUtc = $lastSyncUtc
        WasLoaded   = $loaded
    }
}

function Save-SyncState {
    param(
        [System.Collections.Generic.HashSet[string]]$Managed,
        [hashtable]$Statuses
    )
    $sorted = @($Managed | Sort-Object)
    $statusObj = [ordered]@{}
    foreach ($s in $sorted) {
        if ($Statuses.ContainsKey($s)) {
            $statusObj[$s] = $Statuses[$s]
        }
    }
    $payload = [ordered]@{
        schemaVersion = 2
        lastSyncUtc   = [DateTime]::UtcNow.ToString('o')
        managedSkills = @($sorted)
        skillStatuses = $statusObj
    }
    $json = ($payload | ConvertTo-Json -Depth 6) + "`n"
    [System.IO.File]::WriteAllText($StateFile, $json, $Utf8NoBom)
}

function Update-VaultRegistryAndIndex {
    param(
        [string[]]$SortedManaged,
        [hashtable]$Statuses
    )
    $vaultDirs = @(Get-ChildItem -LiteralPath $VaultSkillsRoot -Directory)
    $vaultDirCount = $vaultDirs.Count

    # 1. Update index.md count ONLY if changed
    if (Test-Path -LiteralPath $VaultIndexFile) {
        $idxText = [System.IO.File]::ReadAllText($VaultIndexFile, $Utf8NoBom)
        $pattern = '(?m)^(\|\s*`skills/`\s*\|\s*可复用流程\s*\|\s*)\d+(\s*个\s*\|)'
        if ($idxText -match $pattern) {
            $newIdxText = [regex]::Replace($idxText, $pattern, "`${1}${vaultDirCount}`${2}")
            if ($newIdxText -ne $idxText) {
                [System.IO.File]::WriteAllText($VaultIndexFile, $newIdxText, $Utf8NoBom)
                Write-SyncLog "[INDEX] Updated skills/ count to $vaultDirCount in index.md"
            }
        }
    }

    # 2. Detect skills missing in CLAUDE.md Section 8
    $missingInClaude = @()
    if (Test-Path -LiteralPath $VaultClaudeFile) {
        $claudeText = [System.IO.File]::ReadAllText($VaultClaudeFile, $Utf8NoBom)
        foreach ($name in $SortedManaged) {
            if ($claudeText -notmatch ("skills/" + [regex]::Escape($name) + "/")) {
                $missingInClaude += $name
            }
        }
    }
    if ($missingInClaude.Count -gt 0) {
        Write-SyncLog "[REGISTRY-WARN] Missing CLAUDE.md Sec.8 intro for: $($missingInClaude -join ', ')"
    }

    # 3. Build deterministic _registry.md (no volatile timestamps so idle runs never dirty Vault mtime)
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add('# 跨 Agent 全局 Skill 注册表（自动生成）')
    $lines.Add('')
    $lines.Add('> 由 `cross-agent-skill-sync` 自动维护。本表仅作全局 Skill 同步状态视图，不计入 `02_知识库/` 统计；运行态状态/日志/备份隔离存于 `%LOCALAPPDATA%\cross-agent-skill-sync\`。')
    if ($missingInClaude.Count -gt 0) {
        $lines.Add('')
        $lines.Add("> [!WARNING] 待补 ``CLAUDE.md`` 技能台账中文简介：**$($missingInClaude -join '、')**")
    }
    $lines.Add('')
    $bt = [char]96
    $exactMd = ($script:IgnoreExact | ForEach-Object { "$bt$_$bt" }) -join '、'
    $prefixMd = ($script:IgnorePrefixes | ForEach-Object { "$bt$_$bt" }) -join '、'
    $lines.Add("- **已纳管跨端技能**：$($SortedManaged.Count) 个")
    $lines.Add("- **Obsidian ${bt}skills/${bt} 实际子目录总数**：$vaultDirCount 个")
    $lines.Add("- **忽略清单（不跨端同步）**：$exactMd；前缀 $prefixMd")
    $lines.Add('')
    $lines.Add('| 技能名 | 文件数 | Antigravity | ClaudeCode | Codex | WorkBuddy | OpenAgents |')
    $lines.Add('|---|---:|---|---|---|---|---|')

    foreach ($name in $SortedManaged) {
        $st = if ($Statuses.ContainsKey($name)) { $Statuses[$name] } else { $null }
        $fc = if ($st -and $null -ne $st.PSObject.Properties['files']) { $st.files } else { '?' }
        $agy = if ($st -and $null -ne $st.PSObject.Properties['Antigravity']) { $st.Antigravity } else { 'UNKNOWN' }
        $cc = if ($st -and $null -ne $st.PSObject.Properties['ClaudeCode']) { $st.ClaudeCode } else { 'UNKNOWN' }
        $cx = if ($st -and $null -ne $st.PSObject.Properties['Codex']) { $st.Codex } else { 'UNKNOWN' }
        $wb = if ($st -and $null -ne $st.PSObject.Properties['WorkBuddy']) { $st.WorkBuddy } else { 'UNKNOWN' }
        $oa = if ($st -and $null -ne $st.PSObject.Properties['OpenAgents']) { $st.OpenAgents } else { 'UNKNOWN' }
        $lines.Add("| ``$name`` | $fc | $agy | $cc | $cx | $wb | $oa |")
    }
    $lines.Add('')

    $newReg = ($lines -join "`n")
    $normNew = $newReg.Replace("`r`n", "`n")
    $shouldWrite = $true
    if (Test-Path -LiteralPath $RegistryFile) {
        $oldReg = [System.IO.File]::ReadAllText($RegistryFile, $Utf8NoBom).Replace("`r`n", "`n")
        if ($oldReg -eq $normNew) {
            $shouldWrite = $false
        }
    }
    if ($shouldWrite) {
        [System.IO.File]::WriteAllText($RegistryFile, $normNew, $Utf8NoBom)
        Write-SyncLog "[REGISTRY] Updated _registry.md ($($SortedManaged.Count) managed, $vaultDirCount total dirs)"
    }
}

function Resolve-AntigravityConflict {
    param(
        [string]$Name,
        [datetime]$LastSyncUtc
    )
    $srcDir = Join-Path $VaultSkillsRoot $Name
    $agyDst = Join-Path $AgySkillsRoot $Name
    if (-not (Test-Path -LiteralPath $srcDir) -or -not (Test-Path -LiteralPath $agyDst)) { return }

    $agyItem = Get-Item -LiteralPath $agyDst -Force
    if ($agyItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { return }

    $srcFiles = @(Get-ManagedFiles -DirPath $srcDir)
    $agyFiles = @(Get-ManagedFiles -DirPath $agyDst)
    $srcMap = @{}
    foreach ($sf in $srcFiles) { $srcMap[$sf.RelKey] = $sf }

    foreach ($af in $agyFiles) {
        if ($srcMap.ContainsKey($af.RelKey)) {
            $sf = $srcMap[$af.RelKey]
            if (-not (Test-SameHardLink -FileA $sf.File.FullName -FileB $af.File.FullName)) {
                $srcHash = (Get-FileHash -LiteralPath $sf.File.FullName -Algorithm SHA256).Hash
                $agyHash = (Get-FileHash -LiteralPath $af.File.FullName -Algorithm SHA256).Hash
                if ($srcHash -ne $agyHash) {
                    if ($af.File.LastWriteTimeUtc -gt $sf.File.LastWriteTimeUtc) {
                        Backup-Path -SourcePath $sf.File.FullName -Label "conflict-obs_${Name}"
                        Copy-Item -LiteralPath $af.File.FullName -Destination $sf.File.FullName -Force
                        Write-SyncLog "[CONFLICT-AGY-WINS] $Name\$($af.RelPath)"
                    } else {
                        Backup-Path -SourcePath $af.File.FullName -Label "conflict-agy_${Name}"
                        Write-SyncLog "[CONFLICT-OBS-WINS] $Name\$($af.RelPath)"
                    }
                }
            }
        } else {
            if ($af.File.LastWriteTimeUtc -gt $LastSyncUtc) {
                $targetInVault = Join-Path $srcDir $af.RelPath
                $parent = Split-Path -Path $targetInVault -Parent
                if (-not (Test-Path -LiteralPath $parent)) {
                    New-Item -ItemType Directory -Path $parent -Force | Out-Null
                }
                Copy-Item -LiteralPath $af.File.FullName -Destination $targetInVault -Force
                Write-SyncLog "[PULL-NEW-FILE] $Name\$($af.RelPath)"
            } else {
                Backup-Path -SourcePath $af.File.FullName -Label "removed-agy_${Name}"
                Write-SyncLog "[PRUNE-AGY-FILE] $Name\$($af.RelPath)"
            }
        }
    }
}

function Sync-SingleSkill {
    param(
        [string]$Name,
        [switch]$ReadOnly
    )

    $srcDir = Join-Path $VaultSkillsRoot $Name
    $srcSkill = Join-Path $srcDir 'SKILL.md'
    if (-not (Test-Path -LiteralPath $srcDir)) {
        throw "Skill directory not found in Obsidian Vault: $srcDir"
    }
    if (-not (Test-CrossAgentFrontmatter -SkillFile $srcSkill)) {
        throw "Invalid or missing cross-agent YAML frontmatter (name + description) in: $srcSkill"
    }

    $srcFiles = @(Get-ManagedFiles -DirPath $srcDir)
    $agyDst = Join-Path $AgySkillsRoot $Name
    $results = @()

    # 1. Antigravity: Real directory + recursive NTFS HardLinks (No-Op when already healthy)
    $agyAlreadyHealthy = $false
    $agyDiag = ''
    if (Test-Path -LiteralPath $agyDst) {
        $agyItem = Get-Item -LiteralPath $agyDst -Force
        if ($agyItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            $agyDiag = 'Directory is ReparsePoint/Junction (Antigravity skips on Windows!)'
        } else {
            $existingAgyFiles = @(Get-ManagedFiles -DirPath $agyDst)
            if ($existingAgyFiles.Count -ne $srcFiles.Count) {
                $agyDiag = "File count mismatch (src=$($srcFiles.Count), agy=$($existingAgyFiles.Count))"
            } else {
                $broken = @()
                foreach ($f in $srcFiles) {
                    $dstFile = Join-Path $agyDst $f.RelPath
                    if (-not (Test-SameHardLink -FileA $f.File.FullName -FileB $dstFile)) {
                        $broken += $f.RelPath
                    }
                }
                if ($broken.Count -eq 0) {
                    $agyAlreadyHealthy = $true
                } else {
                    $agyDiag = "HardLink mismatch/missing: $($broken -join ', ')"
                }
            }
        }
    } else {
        $agyDiag = 'Missing directory'
    }

    if (-not $agyAlreadyHealthy -and -not $ReadOnly) {
        if (-not (Test-Path -LiteralPath $AgySkillsRoot)) {
            New-Item -ItemType Directory -Path $AgySkillsRoot -Force | Out-Null
        }
        Remove-PathSafely -TargetPath $agyDst
        New-Item -ItemType Directory -Path $agyDst -Force | Out-Null

        foreach ($f in $srcFiles) {
            $dstFile = Join-Path $agyDst $f.RelPath
            $dstParent = Split-Path -Path $dstFile -Parent
            if (-not (Test-Path -LiteralPath $dstParent)) {
                New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
            }
            New-Item -ItemType HardLink -Path $dstFile -Target $f.File.FullName | Out-Null
        }

        $brokenAfter = @()
        foreach ($f in $srcFiles) {
            $dstFile = Join-Path $agyDst $f.RelPath
            if (-not (Test-SameHardLink -FileA $f.File.FullName -FileB $dstFile)) {
                $brokenAfter += $f.RelPath
            }
        }
        if ($brokenAfter.Count -eq 0) {
            $agyAlreadyHealthy = $true
            Write-SyncLog "[RELINK-AGY] $Name ($($srcFiles.Count) files)"
        } else {
            $agyDiag = "HardLink mismatch/missing: $($brokenAfter -join ', ')"
        }
    }

    $agyNote = if ($agyAlreadyHealthy) { "RealDir + HardLink ($($srcFiles.Count) files verified)" } else { $agyDiag }
    $results += [PSCustomObject]@{ Skill = $Name; Agent = 'Antigravity'; Status = $(if ($agyAlreadyHealthy) {'PASS'} else {'FAIL'}); Detail = $agyNote; FileCount = $srcFiles.Count }

    # 2. Other Agents: NTFS Directory Junction (No-Op when already healthy)
    $normSrc = Get-NormFullPath -PathValue $srcDir
    foreach ($entry in $JunctionRoots) {
        $agent = $entry.Agent
        $root = $entry.Path
        if (-not (Test-Path -LiteralPath $root)) {
            $results += [PSCustomObject]@{ Skill = $Name; Agent = $agent; Status = 'SKIP'; Detail = "Root missing: $root"; FileCount = $srcFiles.Count }
            continue
        }

        $dst = Join-Path $root $Name
        $ok = $false
        $detail = ''

        if (Test-Path -LiteralPath $dst) {
            $item = Get-Item -LiteralPath $dst -Force
            $target = ($item.Target -join '')
            $skillReadable = Test-Path -LiteralPath (Join-Path $dst 'SKILL.md')
            $normTarget = if ($target) { Get-NormFullPath -PathValue $target } else { '' }
            if ($item.LinkType -eq 'Junction' -and $normTarget -eq $normSrc -and $skillReadable) {
                $ok = $true
                $detail = 'Junction -> Obsidian'
            } else {
                $detail = "Expected Junction -> $srcDir, got LinkType=$($item.LinkType) Target=$target"
            }
        } else {
            $detail = 'Missing Junction'
        }

        if (-not $ok -and -not $ReadOnly) {
            if ((Test-Path -LiteralPath $dst) -and -not ((Get-Item -LiteralPath $dst -Force).Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
                Backup-Path -SourcePath $dst -Label "replace-${agent}_${Name}"
            }
            Remove-PathSafely -TargetPath $dst
            New-Item -ItemType Junction -Path $dst -Target $srcDir | Out-Null

            if (Test-Path -LiteralPath $dst) {
                $item = Get-Item -LiteralPath $dst -Force
                $target = ($item.Target -join '')
                $skillReadable = Test-Path -LiteralPath (Join-Path $dst 'SKILL.md')
                $normTarget = if ($target) { Get-NormFullPath -PathValue $target } else { '' }
                if ($item.LinkType -eq 'Junction' -and $normTarget -eq $normSrc -and $skillReadable) {
                    $ok = $true
                    $detail = 'Junction -> Obsidian'
                    Write-SyncLog "[RELINK-$agent] $Name"
                } else {
                    $detail = "Expected Junction -> $srcDir, got LinkType=$($item.LinkType) Target=$target"
                }
            }
        }

        $results += [PSCustomObject]@{ Skill = $Name; Agent = $agent; Status = $(if ($ok) {'PASS'} else {'FAIL'}); Detail = $detail; FileCount = $srcFiles.Count }
    }

    return $results
}

if (-not $All -and -not $Auto -and [string]::IsNullOrWhiteSpace($SkillName) -and [string]::IsNullOrWhiteSpace($DeleteSkill)) {
    throw 'Specify -SkillName <name>, -All, -Auto, or -DeleteSkill <name>.'
}

Acquire-SyncLock
try {
    $state = Load-SyncState
    $managed = $state.Managed
    $statuses = $state.Statuses

    # Dedicated explicit uninstall path
    if (-not [string]::IsNullOrWhiteSpace($DeleteSkill)) {
        if (Test-IsIgnored -Name $DeleteSkill) {
            throw "Refusing to delete ignored item: $DeleteSkill"
        }
        $obsPath = Join-Path $VaultSkillsRoot $DeleteSkill
        $agyPath = Join-Path $AgySkillsRoot $DeleteSkill
        if (Test-Path -LiteralPath $obsPath) {
            Backup-Path -SourcePath $obsPath -Label "delete-obs_${DeleteSkill}"
            Remove-PathSafely -TargetPath $obsPath
        } elseif (Test-Path -LiteralPath $agyPath) {
            Backup-Path -SourcePath $agyPath -Label "delete-agy_${DeleteSkill}"
        }
        if (Test-Path -LiteralPath $agyPath) { Remove-PathSafely -TargetPath $agyPath }
        foreach ($entry in $JunctionRoots) {
            $jPath = Join-Path $entry.Path $DeleteSkill
            if (Test-Path -LiteralPath $jPath) { Remove-PathSafely -TargetPath $jPath }
        }
        [void]$managed.Remove($DeleteSkill)
        if ($statuses.ContainsKey($DeleteSkill)) { $statuses.Remove($DeleteSkill) }
        Save-SyncState -Managed $managed -Statuses $statuses
        Update-VaultRegistryAndIndex -SortedManaged @($managed | Sort-Object) -Statuses $statuses
        Write-SyncLog "[DELETE-EXPLICIT] Uninstalled $DeleteSkill from Obsidian and all 5 endpoints (backed up)"
        Flush-SyncLog
        if (-not $Quiet) {
            Write-Output "Deleted skill '$DeleteSkill' from Obsidian and all 5 endpoints (backup saved to $BackupRoot)."
        }
        exit 0
    }

    $deletedThisRun = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

    if (-not $VerifyOnly) {
        # Phase 1: Deletion propagation (no resurrection if removed from Obsidian)
        $toCheckDelete = if (-not [string]::IsNullOrWhiteSpace($SkillName)) {
            @($managed | Where-Object { $_.Equals($SkillName, [System.StringComparison]::OrdinalIgnoreCase) })
        } else {
            @($managed)
        }
        foreach ($m in $toCheckDelete) {
            $obsPath = Join-Path $VaultSkillsRoot $m
            if (-not (Test-Path -LiteralPath $obsPath)) {
                $agyPath = Join-Path $AgySkillsRoot $m
                if (Test-Path -LiteralPath $agyPath) {
                    Backup-Path -SourcePath $agyPath -Label "deleted-in-obs_${m}"
                    Remove-PathSafely -TargetPath $agyPath
                }
                foreach ($entry in $JunctionRoots) {
                    $jPath = Join-Path $entry.Path $m
                    if (Test-Path -LiteralPath $jPath) { Remove-PathSafely -TargetPath $jPath }
                }
                [void]$managed.Remove($m)
                if ($statuses.ContainsKey($m)) { $statuses.Remove($m) }
                [void]$deletedThisRun.Add($m)
                Write-SyncLog "[DELETE-SYNC] Removed '$m' across all 5 endpoints (deleted from Obsidian)"
            }
        }

        # Ensure skills newly placed directly in Obsidian are registered
        if (-not [string]::IsNullOrWhiteSpace($SkillName)) {
            $directPath = Join-Path $VaultSkillsRoot $SkillName
            if ((Test-Path -LiteralPath $directPath) -and -not (Test-IsIgnored -Name $SkillName)) {
                if (Test-CrossAgentFrontmatter -SkillFile (Join-Path $directPath 'SKILL.md')) {
                    [void]$managed.Add($SkillName)
                }
            }
        } else {
            foreach ($vd in @(Get-ChildItem -LiteralPath $VaultSkillsRoot -Directory)) {
                if (Test-IsIgnored -Name $vd.Name) { continue }
                if (Test-CrossAgentFrontmatter -SkillFile (Join-Path $vd.FullName 'SKILL.md')) {
                    [void]$managed.Add($vd.Name)
                }
            }
        }

        # Phase 2: Bidirectional reverse adoption across all 5 agent skill folders
        $normVaultSkillsRoot = Get-NormFullPath -PathValue $VaultSkillsRoot
        $agentScanRoots = @(@{ Agent = 'Antigravity'; Path = $AgySkillsRoot }) + $JunctionRoots
        foreach ($ar in $agentScanRoots) {
            if (-not (Test-Path -LiteralPath $ar.Path)) { continue }
            $candDirs = if (-not [string]::IsNullOrWhiteSpace($SkillName)) {
                $p = Join-Path $ar.Path $SkillName
                if (Test-Path -LiteralPath $p) { @(Get-Item -LiteralPath $p -Force) } else { @() }
            } else {
                @(Get-ChildItem -LiteralPath $ar.Path -Directory)
            }

            foreach ($cd in $candDirs) {
                if (-not $cd.PSIsContainer) { continue }
                $cname = $cd.Name
                if (Test-IsIgnored -Name $cname) { continue }
                if ($deletedThisRun.Contains($cname)) { continue }
                $vaultTarget = Join-Path $VaultSkillsRoot $cname
                if (Test-Path -LiteralPath $vaultTarget) { continue }

                if ($cd.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                    $t = ($cd.Target -join '')
                    if ($t -and (Get-NormFullPath -PathValue $t).StartsWith($normVaultSkillsRoot + '\')) {
                        continue
                    }
                }

                $sf = Join-Path $cd.FullName 'SKILL.md'
                if (-not (Test-CrossAgentFrontmatter -SkillFile $sf)) { continue }

                Copy-Item -LiteralPath $cd.FullName -Destination $vaultTarget -Recurse -Force
                $srcCnt = @(Get-ManagedFiles -DirPath $cd.FullName).Count
                $dstCnt = @(Get-ManagedFiles -DirPath $vaultTarget).Count
                if ($srcCnt -ne $dstCnt) {
                    Remove-PathSafely -TargetPath $vaultTarget
                    throw "Adopt file count mismatch for $cname from $($ar.Agent): src=$srcCnt dst=$dstCnt"
                }
                [void]$managed.Add($cname)
                Write-SyncLog "[ADOPT] Adopted '$cname' from $($ar.Agent) into Obsidian ($dstCnt files)"
            }
        }
    }

    # Determine targets for Phase 3 & Phase 4
    $targets = @()
    if (-not [string]::IsNullOrWhiteSpace($SkillName)) {
        if (-not $deletedThisRun.Contains($SkillName) -and (Test-Path -LiteralPath (Join-Path $VaultSkillsRoot $SkillName))) {
            $targets = @($SkillName)
        }
    } else {
        $targets = @($managed | Sort-Object)
    }

    # Phase 3: Antigravity broken-hardlink conflict resolution (newest wins + backup)
    if (-not $VerifyOnly) {
        foreach ($t in $targets) {
            Resolve-AntigravityConflict -Name $t -LastSyncUtc $state.LastSyncUtc
        }
    }

    # Phase 4: Idempotent forward sync (Obsidian -> 5 endpoints) + verification
    $allResults = @()
    foreach ($t in $targets) {
        $res = Sync-SingleSkill -Name $t -ReadOnly:$VerifyOnly
        $allResults += $res
        if ($res.Count -gt 0) {
            $row = [ordered]@{ files = $res[0].FileCount }
            foreach ($r in $res) { $row[$r.Agent] = $r.Status }
            $statuses[$t] = [PSCustomObject]$row
        }
    }

    # Phase 5: Save state, index.md count, CLAUDE.md drift detection, _registry.md
    if (-not $VerifyOnly) {
        $sortedManaged = @($managed | Sort-Object)
        Save-SyncState -Managed $managed -Statuses $statuses
        Update-VaultRegistryAndIndex -SortedManaged $sortedManaged -Statuses $statuses
    }

    if (-not $Quiet) {
        foreach ($skip in @($script:IgnoreExact)) {
            if ($skip -like 'copilot-*' -or $skip -eq '.system') { continue }
        }
        $allResults | Format-Table Skill, Agent, Status, Detail -AutoSize
    }

    $failed = @($allResults | Where-Object { $_.Status -eq 'FAIL' })
    if ($failed.Count -gt 0) {
        Write-SyncLog "[FAIL] $($failed.Count) endpoint check(s) failed."
        Flush-SyncLog
        Write-Error "Verification failed for $($failed.Count) target(s)."
        exit 1
    }

    if (-not $Quiet) {
        Write-Output "ALL CHECKS PASSED ($($targets.Count) skill(s), $($allResults.Count) endpoint check(s))."
    }
    Flush-SyncLog
} finally {
    Release-SyncLock
}
