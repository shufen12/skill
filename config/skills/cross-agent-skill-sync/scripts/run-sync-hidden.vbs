Dim shell, cmd
Set shell = CreateObject("WScript.Shell")
cmd = """C:\Program Files\PowerShell\7\pwsh.exe"" -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File ""C:\Users\ShuFen\Documents\Obsidian Vault\skills\cross-agent-skill-sync\scripts\sync-skill.ps1"" -Auto -Quiet"
shell.Run cmd, 0, True
