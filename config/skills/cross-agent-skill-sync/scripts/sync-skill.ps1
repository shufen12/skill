[CmdletBinding()]
param(
    [string]$SkillName,
    [switch]$All,
    [switch]$VerifyOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$VaultSkillsRoot = 'C:\Users\ShuFen\Documents\Obsidian Vault\skills'
$AgySkillsRoot = 'C:\Users\ShuFen\.gemini\config\skills'
$JunctionRoots = @(
    @{ Agent = 'ClaudeCode'; Path = 'C:\Users\ShuFen\.claude\skills' },
    @{ Agent = 'Codex';      Path = 'C:\Users\ShuFen\.codex\skills' },
    @{ Agent = 'WorkBuddy';  Path = 'C:\Users\ShuFen\.workbuddy\skills' },
    @{ Agent = 'OpenAgents'; Path = 'C:\Users\ShuFen\.agents\skills' }
)

function Test-CrossAgentFrontmatter {
    param([string]$SkillFile)
    if (-not (Test-Path -LiteralPath $SkillFile)) { return $false }
    $raw = Get-Content -LiteralPath $SkillFile -Raw -Encoding UTF8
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

function Sync-SingleSkill {
    param([string]$Name)

    $srcDir = Join-Path $VaultSkillsRoot $Name
    $srcSkill = Join-Path $srcDir 'SKILL.md'
    if (-not (Test-Path -LiteralPath $srcDir)) {
        throw "Skill directory not found in Obsidian Vault: $srcDir"
    }
    if (-not (Test-CrossAgentFrontmatter -SkillFile $srcSkill)) {
        throw "Invalid or missing cross-agent YAML frontmatter (name + description) in: $srcSkill"
    }

    $srcFiles = @(Get-ChildItem -LiteralPath $srcDir -Recurse -Force -File | Where-Object {
        $_.FullName -notmatch '\\\.git(\\|$)' -and $_.Name -notlike '~$*' -and $_.Name -notlike '*.tmp'
    })

    $agyDst = Join-Path $AgySkillsRoot $Name
    $results = @()

    # 1. Antigravity: Real directory + recursive NTFS HardLinks (avoids Windows ReparsePoint skip)
    if (-not $VerifyOnly) {
        if (-not (Test-Path -LiteralPath $AgySkillsRoot)) {
            New-Item -ItemType Directory -Path $AgySkillsRoot -Force | Out-Null
        }
        Remove-PathSafely -TargetPath $agyDst
        New-Item -ItemType Directory -Path $agyDst -Force | Out-Null

        foreach ($f in $srcFiles) {
            $rel = $f.FullName.Substring($srcDir.Length).TrimStart('\')
            $dstFile = Join-Path $agyDst $rel
            $dstParent = Split-Path -Path $dstFile -Parent
            if (-not (Test-Path -LiteralPath $dstParent)) {
                New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
            }
            New-Item -ItemType HardLink -Path $dstFile -Target $f.FullName | Out-Null
        }
    }

    # Verify Antigravity
    $agyOk = $true
    $agyNote = ''
    if (-not (Test-Path -LiteralPath $agyDst)) {
        $agyOk = $false; $agyNote = 'Missing directory'
    } else {
        $agyItem = Get-Item -LiteralPath $agyDst -Force
        if ($agyItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            $agyOk = $false; $agyNote = 'Directory is ReparsePoint/Junction (Antigravity skips on Windows!)'
        } else {
            $broken = @()
            foreach ($f in $srcFiles) {
                $rel = $f.FullName.Substring($srcDir.Length).TrimStart('\')
                $dstFile = Join-Path $agyDst $rel
                if (-not (Test-SameHardLink -FileA $f.FullName -FileB $dstFile)) {
                    $broken += $rel
                }
            }
            if ($broken.Count -gt 0) {
                $agyOk = $false
                $agyNote = "HardLink mismatch/missing: $($broken -join ', ')"
            } else {
                $agyNote = "RealDir + HardLink ($($srcFiles.Count) files verified)"
            }
        }
    }
    $results += [PSCustomObject]@{ Skill = $Name; Agent = 'Antigravity'; Status = $(if ($agyOk) {'PASS'} else {'FAIL'}); Detail = $agyNote }

    # 2. Other Agents: NTFS Directory Junction
    foreach ($entry in $JunctionRoots) {
        $agent = $entry.Agent
        $root = $entry.Path
        if (-not (Test-Path -LiteralPath $root)) {
            $results += [PSCustomObject]@{ Skill = $Name; Agent = $agent; Status = 'SKIP'; Detail = "Root missing: $root" }
            continue
        }

        $dst = Join-Path $root $Name
        if (-not $VerifyOnly) {
            Remove-PathSafely -TargetPath $dst
            New-Item -ItemType Junction -Path $dst -Target $srcDir | Out-Null
        }

        $ok = $false
        $detail = ''
        if (Test-Path -LiteralPath $dst) {
            $item = Get-Item -LiteralPath $dst -Force
            $target = ($item.Target -join '')
            $skillReadable = Test-Path -LiteralPath (Join-Path $dst 'SKILL.md')
            $normTarget = if ($target) { [System.IO.Path]::GetFullPath($target).TrimEnd('\').ToLowerInvariant() } else { '' }
            $normSrc = [System.IO.Path]::GetFullPath($srcDir).TrimEnd('\').ToLowerInvariant()
            if ($item.LinkType -eq 'Junction' -and $normTarget -eq $normSrc -and $skillReadable) {
                $ok = $true
                $detail = "Junction -> Obsidian"
            } else {
                $detail = "Expected Junction -> $srcDir, got LinkType=$($item.LinkType) Target=$target"
            }
        } else {
            $detail = 'Missing Junction'
        }
        $results += [PSCustomObject]@{ Skill = $Name; Agent = $agent; Status = $(if ($ok) {'PASS'} else {'FAIL'}); Detail = $detail }
    }

    return $results
}

if (-not $All -and [string]::IsNullOrWhiteSpace($SkillName)) {
    throw 'Specify -SkillName <name> or -All.'
}

$targets = @()
if ($All) {
    $dirs = Get-ChildItem -LiteralPath $VaultSkillsRoot -Directory
    foreach ($d in $dirs) {
        if ($d.Name -like 'copilot-*') {
            Write-Output "[SKIP-PLUGIN] $($d.Name) (Obsidian Copilot plugin skill; pass -SkillName explicitly to sync)"
            continue
        }
        $sf = Join-Path $d.FullName 'SKILL.md'
        if (Test-CrossAgentFrontmatter -SkillFile $sf) {
            $targets += $d.Name
        } else {
            Write-Output "[SKIP-LEGACY] $($d.Name) (no cross-agent YAML name/description frontmatter)"
        }
    }
} else {
    $targets = @($SkillName)
}

$allResults = @()
foreach ($t in $targets) {
    $allResults += Sync-SingleSkill -Name $t
}

$allResults | Format-Table -AutoSize
$failed = @($allResults | Where-Object { $_.Status -eq 'FAIL' })
if ($failed.Count -gt 0) {
    Write-Error "Verification failed for $($failed.Count) target(s)."
    exit 1
}
Write-Output "ALL CHECKS PASSED ($($targets.Count) skill(s), $($allResults.Count) endpoint check(s))."
