# OneClaw Gateway 自动守护脚本
# 功能：检测Gateway状态，断开自动重连

$cliPath = "C:\Users\Administrator\AppData\Local\Programs\OneClaw\OneClaw-CLI.exe"
$oneclawPath = "C:\Users\Administrator\AppData\Local\Programs\OneClaw\OneClaw.exe"
$logFile = "D:\OpenClaw\data\.openclaw\workspace\logs\watchdog.log"

# 创建日志目录
New-Item (Split-Path $logFile) -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null

function Write-Log {
    param($msg)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$ts $msg" | Out-File $logFile -Append -Encoding UTF8
}

function Test-Gateway {
    try {
        $result = & $cliPath gateway status 2>&1
        return ($result -match "running|ok|connected")
    } catch {
        return $false
    }
}

function Restart-Gateway {
    Write-Log "Gateway断开，正在重连..."
    try {
        # 先尝试重启Gateway服务
        & $cliPath gateway restart 2>&1 | Out-Null
        Start-Sleep -Seconds 10
        
        if (Test-Gateway) {
            Write-Log "Gateway重连成功"
            return $true
        }
        
        # 如果服务重启失败，重启整个OneClaw
        Write-Log "服务重启失败，重启OneClaw..."
        Get-Process -Name "OneClaw*" -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep -Seconds 3
        Start-Process $oneclawPath
        Start-Sleep -Seconds 15
        
        if (Test-Gateway) {
            Write-Log "OneClaw重启成功"
            return $true
        }
        
        Write-Log "重连失败，等待下次重试"
        return $false
    } catch {
        Write-Log "重连异常: $_"
        return $false
    }
}

# 主循环
Write-Log "=== 守护脚本启动 ==="
while ($true) {
    if (-not (Test-Gateway)) {
        Restart-Gateway
    }
    Start-Sleep -Seconds 60  # 每60秒检查一次
}
