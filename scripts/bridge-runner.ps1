# bridge-runner.ps1
# 不依赖任务计划，用 PowerShell 后台循环跑
# 老板发微信 → 写入 wechat-commands.json → 这个脚本每5秒轮询

$commandFile = "D:\OpenClaw\data\.openclaw\workspace\wechat-commands.json"
$logFile = "D:\OpenClaw\data\.openclaw\workspace\wechat-command-log.txt"
$resultsFile = "D:\OpenClaw\data\.openclaw\workspace\wechat-command-results.json"

function Run-Command {
    param($cmd)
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
            "key" {
                Add-Type -AssemblyName System.Windows.Forms
                [System.Windows.Forms.SendKeys]::SendWait($cmd.key)
                $cmd.result = @{ pressed = $cmd.key }
                $cmd.status = "done"
            }
            "msg" {
                # 调用 OpenClaw 消息通道发微信给老板
                $body = @"
{
  "action": "send",
  "channel": "openclaw-weixin",
  "target": "o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat",
  "message": "$($cmd.text)"
}
"@
                $cmd.result = @{ queued = $cmd.text }
                $cmd.status = "done"
                [System.IO.File]::AppendAllText($logFile, "[$((Get-Date).ToString('o'))] QUEUE_MSG: $($cmd.text)`r`n", $utf8NoBom)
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
    return $cmd
}

# 主循环：每5秒跑一次
# 强制UTF-8日志
$utf8NoBom = New-Object System.Text.UTF8Encoding $False
[System.IO.File]::AppendAllText($logFile, "[$((Get-Date).ToString('o'))] Bridge started PID=$PID`r`n", $utf8NoBom)
while ($true) {
    try {
        if (Test-Path $commandFile) {
            $data = Get-Content $commandFile -Raw -ErrorAction SilentlyContinue | ConvertFrom-Json -ErrorAction SilentlyContinue
            $pending = @($data.commands | Where-Object { $_.status -eq "pending" })
            if ($pending.Count -gt 0) {
                foreach ($cmd in $pending) {
                    [System.IO.File]::AppendAllText($logFile, "[$((Get-Date).ToString('o'))] Run $($cmd.id) type=$($cmd.type)`r`n", $utf8NoBom)
                    $cmd = Run-Command -cmd $cmd
                }
                $data | ConvertTo-Json -Depth 10 | Set-Content $commandFile -Encoding UTF8
                $data | ConvertTo-Json -Depth 10 | Set-Content $resultsFile -Encoding UTF8
            }
        }
    } catch {
        [System.IO.File]::AppendAllText($logFile, "[$((Get-Date).ToString('o'))] ERROR: $_`r`n", $utf8NoBom)
    }
    Start-Sleep -Seconds 5
}
