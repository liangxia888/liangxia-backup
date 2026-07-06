# heartbeat-monitor.ps1
# 整点准点推送汇报（不依赖会话）
# 用法：注册到 Windows 任务计划，每小时55分/00分触发
$logFile = "D:\OpenClaw\data\.openclaw\workspace\heartbeat-monitor.log"
$reportFile = "D:\OpenClaw\data\.openclaw\workspace\heartbeat-report.txt"
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

function Send-WeChat {
    param([string]$msg)
    $log = "[$timestamp] $msg`n"
    Add-Content -Path $logFile -Value $log
    # 实际发送由 OpenClaw 监控此文件变化触发
}

# 整点推送（由任务计划 HH:00 触发）
if ((Get-Date -Format "mm") -eq "00") {
    $report = Get-Content $reportFile -Raw -ErrorAction SilentlyContinue
    if ($report) {
        Send-WeChat "⏰ $(Get-Date -Format 'HH:00') 整点汇报`n`n$report"
    } else {
        Send-WeChat "⏰ $(Get-Date -Format 'HH:00') 整点汇报（无草稿）"
    }
}
