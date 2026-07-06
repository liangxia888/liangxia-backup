$ErrorActionPreference = "Stop"

# Prepare JSON argv as a single string
$jsonArgv = '["python","D:/OpenClaw/data/.openclaw/workspace/scripts/liangxia_watchdog.py"]'

# Use call operator & with array, each as separate arg
# Critical: when passed via array, each element is a separate arg
$cmdArgs = @(
    "cron",
    "add",
    "--name", "liangxia-watchdog",
    "--every", "30m",
    "--command-argv", $jsonArgv,
    "--description", "liangxia watchdog every 30 min",
    "--command-cwd", "D:/OpenClaw/data/.openclaw/workspace"
)

# Debug: each separate arg
Write-Host "Args count: $($cmdArgs.Count)" -ForegroundColor Yellow
for ($i = 0; $i -lt $cmdArgs.Count; $i++) {
    Write-Host "  [$i] $($cmdArgs[$i])" -ForegroundColor Gray
}

$proc = Start-Process -FilePath "openclaw" -ArgumentList $cmdArgs -WorkingDirectory "D:\OpenClaw" -RedirectStandardOutput "D:\OpenClaw\npm_global\cron_add8.txt" -RedirectStandardError "D:\OpenClaw\npm_global\cron_add8_err.txt" -WindowStyle Hidden -PassThru -Wait
Write-Host "Exited: $($proc.ExitCode)" -ForegroundColor Cyan
