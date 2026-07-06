Write-Host "=== 所有 python / pythonw 进程（按命令行筛）==="
$procs = Get-CimInstance Win32_Process | Where-Object { 
    $_.Name -eq 'python.exe' -or $_.Name -eq 'pythonw.exe' 
}
Write-Host "总数: $($procs.Count)"
$procs | ForEach-Object {
    $cmd = $_.CommandLine
    $short = if ($cmd.Length -gt 200) { $cmd.Substring(0, 200) + '...' } else { $cmd }
    Write-Host "[$($_.ProcessId)] $($_.Name) $($_.CreationDate) $short"
}

Write-Host "`n=== watchdog.py 进程 ==="
$w = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*watchdog.py*' }
Write-Host "watchdog 数: $($w.Count)"
$w | ForEach-Object {
    $cmd = $_.CommandLine
    Write-Host "[$($_.ProcessId)] $($_.Name) $($_.CreationDate)"
    Write-Host "    CMD: $($cmd)"
}