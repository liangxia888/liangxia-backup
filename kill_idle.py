"""kill_idle.py - 杀掉所有 idle_evolve 进程"""
import subprocess, sys, time
sys.stdout.reconfigure(encoding='utf-8')

# 用 Python 的 ctypes 直接杀
import ctypes
import ctypes.wintypes
import re

def get_pids_by_cmd(pattern):
    cmd = ['powershell', '-NoProfile', '-Command',
           f'Get-CimInstance Win32_Process | Where-Object {{ $_.CommandLine -like "*{pattern}*" }} | Select-Object -ExpandProperty ProcessId']
    r = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace')
    pids = []
    for line in r.stdout.split('\n'):
        line = line.strip()
        if line.isdigit():
            pids.append(int(line))
    return pids

pids = get_pids_by_cmd('idle_evolve')
print(f'找到 idle_evolve PIDs: {pids}')

for pid in pids:
    print(f'杀 PID {pid}')
    subprocess.run(['taskkill', '/F', '/PID', str(pid)],
                   capture_output=True, text=True, encoding='utf-8', errors='replace')

time.sleep(2)
remaining = get_pids_by_cmd('idle_evolve')
print(f'剩余: {remaining}')

# 启动新的 v2
print('\n=== 启动 idle_evolve v2 ===')
PYTHONW = r'C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe'
SCRIPT = r'D:\OpenClaw\data\.openclaw\workspace\idle_evolve.py'
subprocess.Popen(
    [PYTHONW, SCRIPT],
    creationflags=0x00000008 | 0x00000200,
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL,
    close_fds=True,
)
time.sleep(4)

final = get_pids_by_cmd('idle_evolve')
print(f'启动后 idle_evolve PIDs: {final}')

# 立即清队列 + 验证 v2 会自动入队
print('\n=== 清队列，看 v2 是否自动入队 ===')
subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" clear',
               shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace')

# v2 用 last_evolve_ts（999 分钟前立即触发）
# 但 last_evolve_ts 是旧的 → 应该触发
# 不主动改 last_evolve_ts，因为 v2 看的是 watchdog 健康 + last_evolve_age

print('等 75 秒看 v2 是否入队...')
time.sleep(75)

r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                   shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace')
print('\n=== 队列状态 ===')
print(r.stdout)

log = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.out'
if __import__('os').path.exists(log):
    s = open(log, 'r', encoding='utf-8').read()
    if s.strip():
        print(f'\n=== 日志 ===\n{s}')