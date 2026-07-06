"""test_live_daemon.py - 测试 daemon 持续运行"""
import subprocess, sys, time
sys.stdout.reconfigure(encoding='utf-8')

WORKSPACE = r'D:\OpenClaw\data\.openclaw\workspace'
TQ = f'python "{WORKSPACE}\\task_queue.py"'

def run(cmd, show=True):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       encoding='utf-8', errors='replace', timeout=30)
    out = r.stdout + r.stderr
    if show and out:
        print(out, end='')
    return out

# 现有进程
print('=== 当前 daemon 进程 ===')
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"')

# 杀所有
print('\n=== 杀旧 daemon ===')
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; Start-Sleep 2; (Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' }).Count"')

# 起 1 个
print('\n=== 起 1 个 daemon ===')
subprocess.Popen('cmd /c "D:\\OpenClaw\\data\\.openclaw\\workspace\\start_daemon.bat"',
                 shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(3)

run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"')

# 清 + 加任务
run(f'{TQ} clear')
run(f'{TQ} add "老板测试任务：daemon 持续运行？" 9')
time.sleep(3)
run(f'{TQ} list')

# 日志
log = r'D:\OpenClaw\data\.openclaw\runtime\queue_daemon.out'
try:
    s = open(log, 'r', encoding='utf-8').read()
    print(f'\n=== daemon 日志 ===\n{s}')
except FileNotFoundError:
    print('日志不存在')

err = r'D:\OpenClaw\data\.openclaw\runtime\queue_daemon.err'
try:
    s = open(err, 'r', encoding='utf-8').read()
    if s.strip():
        print(f'\n=== daemon 错误 ===\n{s}')
except FileNotFoundError:
    pass

# 进程仍在？
print('\n=== 30 秒后再查 daemon 进程 ===')
time.sleep(30)
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"')

# 再加一条，看是否仍在消费
run(f'{TQ} add "30 秒后的第二条任务" 8')
time.sleep(3)
run(f'{TQ} list')