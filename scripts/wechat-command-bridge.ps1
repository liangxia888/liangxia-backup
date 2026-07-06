# wechat-command-bridge.ps1
# 微信指令 → 电脑自动执行
# 老板发微信消息 → 写入 wechat-commands.json → 本脚本轮询执行
# 用法：注册到 Windows 任务计划，每30秒跑一次

$commandFile = "D:\OpenClaw\data\.openclaw\workspace\wechat-commands.json"
$logFile = "D:\OpenClaw\data\.openclaw\workspace\wechat-command-log.txt"
$resultsFile = "D:\OpenClaw\data\.openclaw\workspace\wechat-command-results.json"

if (-not (Test-Path $commandFile)) { exit 0 }

$commands = Get-Content $commandFile -Raw | ConvertFrom-Json
if (-not $commands.commands) { exit 0 }

$results = @()
foreach ($cmd in $commands.commands) {
    if ($cmd.status -eq "pending") {
        $cmd.status = "running"
        $cmd.startedAt = (Get-Date).ToString("o")
        try {
            switch ($cmd.type) {
                "screenshot" {
                    Add-Type -AssemblyName System.Windows.Forms
                    Add-Type -AssemblyName System.Drawing
                    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
                    $bmp = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height
                    $g = [System.Drawing.Graphics]::FromImage($bmp)
                    $g.CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)
                    $path = "D:\OpenClaw\data\.openclaw\workspace\screenshots\screen-$(Get-Date -Format 'yyyyMMdd-HHmmss').png"
                    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
                    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
                    $cmd.result = @{ path = $path; size = "$($screen.Width)x$($screen.Height)" }
                    $cmd.status = "done"
                }
                "exec" {
                    $output = Invoke-Expression $cmd.command 2>&1 | Out-String
                    $cmd.result = @{ output = $output.Substring(0, [Math]::Min(2000, $output.Length)) }
                    $cmd.status = "done"
                }
                "click" {
                    Add-Type -AssemblyName System.Windows.Forms
                    [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point($cmd.x, $cmd.y)
                    $cmd.result = @{ clicked = "$($cmd.x),$($cmd.y)" }
                    $cmd.status = "done"
                }
                "type" {
                    Add-Type -AssemblyName System.Windows.Forms
                    [System.Windows.Forms.SendKeys]::SendWait($cmd.text)
                    $cmd.result = @{ typed = $cmd.text }
                    $cmd.status = "done"
                }
                default {
                    $cmd.status = "error"
                    $cmd.error = "Unknown type: $($cmd.type)"
                }
            }
        } catch {
            $cmd.status = "error"
            $cmd.error = $_.Exception.Message
        }
        $cmd.completedAt = (Get-Date).ToString("o")
    }
    $results += $cmd
}

# 写回结果
@{ commands = $results; lastRun = (Get-Date).ToString("o") } | ConvertTo-Json -Depth 10 | Set-Content $resultsFile -Encoding UTF8
