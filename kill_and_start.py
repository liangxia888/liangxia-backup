"""kill_and_start.py - Python 杀 + 真后台启动 idle_evolve"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

# 杀
r = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace'
)

time.sleep(2)

# 删 last_evolve
if os.path.exists(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'):
    os.remove(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt')

PYTHONW = r'C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe'
SCRIPT = r'D:\OpenClaw\data\.openclaw\workspace\idle_evolve.py'

subprocess.Popen(
    [PYTHONW, SCRIPT],
    creationflags=0x00000008 | 0x00000200,
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    stdin=subprocess.DEVNULL, close_fds=True,
)
print('已起 v2')
time.sleep(3)

# 看进程
r2 = subprocess.run(
    ['powershell', '-NoProfile', '-Command',
     'Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize'],
    capture_output=True, text=True, encoding='utf-8', errors='replace'
)
print('进程:')
print(r2.stdout)

# 看 idle_evolve.out
time.sleep(3)
log = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.out'
if os.path.exists(log):
    s = open(log, 'r', encoding='utf-8').read()
    print(f'日志 size: {os.path.getsize(log)}')
    if s.strip():
        print(s)

# 看队列
r3 = subprocess.run(
    'python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
    shell=True, capture_output=True, text=True, encoding='utf-8'
)
print('队列:')
print(r3.stdout)