"""spawn_idle.py - 重启 idle_evolve v2"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

PYTHONW = r'C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe'
SCRIPT = r'D:\OpenClaw\data\.openclaw\workspace\idle_evolve.py'

# 杀旧
r = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace'
)
time.sleep(2)

# 删 last_evolve_ts 让立即触发
if os.path.exists(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'):
    os.remove(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt')

# 启
subprocess.Popen(
    [PYTHONW, SCRIPT],
    creationflags=0x00000008 | 0x00000200,
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, close_fds=True,
)
print('已起 idle_evolve v2')
time.sleep(3)

# 验证
r2 = subprocess.run(
    ['powershell', '-NoProfile', '-Command',
     'Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize'],
    capture_output=True, text=True, encoding='utf-8', errors='replace'
)
print('进程:')
print(r2.stdout)

# 等 5 秒看是否入队
time.sleep(5)
r3 = subprocess.run(
    'python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
    shell=True, capture_output=True, text=True, encoding='utf-8'
)
print('队列:')
print(r3.stdout)