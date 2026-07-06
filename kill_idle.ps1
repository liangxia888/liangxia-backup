$procs = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*idle_evolve*' }
Write-Host "找到 idle_evolve 进程: $($procs.Count) 个"
foreach ($p in $procs) {
    Write-Host "杀 PID $($p.ProcessId) (创建于 $($p.CreationDate))"
    Stop-Process -Id $p.ProcessId -Force
}
Start-Sleep 2
$remaining = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*idle_evolve*' }
Write-Host "剩余: $($remaining.Count) 个"