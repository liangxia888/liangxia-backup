"""wait_long.py - 观察 75 秒，看 idle_evolve 是否真的入队"""
import time, os, subprocess, sys
sys.stdout.reconfigure(encoding='utf-8')

# 确保 last_evolve_ts 不存在
if os.path.exists(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'):
    os.remove(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt')
print('last_evolve_ts 已删')

# 清队列
subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" clear',
               shell=True, check=False, capture_output=True, encoding='utf-8')

# 心跳刚刷（保证 watchdog_alive）
import json
from datetime import datetime, timezone, timedelta
now = datetime.now(timezone(timedelta(hours=8))).replace(tzinfo=None).isoformat()
with open(r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping', 'w', encoding='utf-8') as f:
    json.dump({'last_ping': now + '+08:00', 'pid': 99999, 'uptime_count': 999, 'first_ping': now}, f)
print(f'心跳已刷: {now}')

# 先杀掉可能残留的 idle_evolve
r = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep 2"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace'
)

# 起 v2
print('\n=== 启动 idle_evolve v2 ===')
PYTHONW = r'C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe'
SCRIPT = r'D:\OpenClaw\data\.openclaw\workspace\idle_evolve.py'
subprocess.Popen(
    [PYTHONW, SCRIPT],
    creationflags=0x00000008 | 0x00000200,
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL,
    close_fds=True,
)

print('等 75 秒（idle_evolve 第 1 次扫描）...')
for i in range(15):
    time.sleep(5)
    r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                       shell=True, capture_output=True, text=True, encoding='utf-8',
                       errors='replace', timeout=5)
    out = r.stdout
    line = out.split('\n')[3] if '\n' in out else ''
    print(f'  t={i*5+5}s: {line.strip()}')

# 看日志
print('\n=== 日志 ===')
log = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.out'
if os.path.exists(log):
    s = open(log, 'r', encoding='utf-8').read()
    print(f'out size: {os.path.getsize(log)}')
    if s.strip():
        print(s)
err = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.err'
if os.path.exists(err) and os.path.getsize(err) > 0:
    print(f'\n=== err ===\n{open(err, "r", encoding="utf-8").read()}')

# 最终队列
r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                   shell=True, capture_output=True, text=True, encoding='utf-8',
                   errors='replace', timeout=5)
print('\n=== 最终队列 ===')
print(r.stdout)