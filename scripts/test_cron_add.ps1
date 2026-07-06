$ErrorActionPreference = "Stop"
$ErrorActionPreference = "Continue"

# Use a wrapper JSON file
$argvJson = '["python", "D:/OpenClaw/data/.openclaw/workspace/scripts/liangxia_watchdog.py"]'

# Build the command array - no nested quotes
$cmd = @(
    "cron",
    "add",
    "--name", "liangxia-watchdog",
    "--every", "30m",
    "--command-argv", $argvJson,
    "--description", "liangxia watchdog",
    "--command-cwd", "D:/OpenClaw/data/.openclaw/workspace"
)

# Try a syntax-only validation: show what the parser does
$argsText = $cmd -join " "
Write-Host "ARGV: $argsText" -ForegroundColor Yellow

# Use & operator instead of Start-Process to inherit env
$proc = Start-Process -FilePath "openclaw" -ArgumentList $cmd -WorkingDirectory "D:\OpenClaw" -RedirectStandardOutput "D:\OpenClaw\npm_global\cron_add7.txt" -RedirectStandardError "D:\OpenClaw\npm_global\cron_add7_err.txt" -WindowStyle Hidden -PassThru
Write-Host "Started PID: $($proc.Id)"
