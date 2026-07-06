"""test_idle.py - 测试 idle_evolve 守护进程"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

def run(cmd, show=True):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       encoding='utf-8', errors='replace', timeout=30)
    out = r.stdout + r.stderr
    if show and out:
        print(out, end='')
    return out

# 1. 杀旧 idle
print('=== 杀旧 idle_evolve ===')
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"')
time.sleep(2)

# 2. 清队列
run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" clear')

# 3. 启动 idle_evolve
print('\n=== 启动 idle_evolve ===')
subprocess.Popen('cmd /c "D:\\OpenClaw\\data\\.openclaw\\workspace\\start_idle_evolve.bat"',
                 shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(3)

# 4. 模拟老板 6 分钟前发过消息
ts = (datetime if False else __import__('datetime').datetime.now()).isoformat()
from datetime import datetime, timedelta
ts_old = (datetime.now() - timedelta(minutes=6)).strftime('%Y-%m-%dT%H:%M:%S')
last_msg_file = r'D:\OpenClaw\data\.openclaw\runtime\last_boss_msg.txt'
with open(last_msg_file, 'w', encoding='utf-8') as f:
    f.write(ts_old)
print(f'\n=== 模拟老板最后消息: {ts_old} (6 分钟前) ===')

# 5. 等 70 秒
print('\n=== 等 70 秒看是否入队 ===')
time.sleep(70)

# 6. 看队列
run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list')

# 7. 日志
log = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.out'
if os.path.exists(log):
    print(f'\n=== idle_evolve 日志 ===')
    print(open(log, 'r', encoding='utf-8').read())

# 8. 进程
print('\n=== idle_evolve 进程 ===')
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"')