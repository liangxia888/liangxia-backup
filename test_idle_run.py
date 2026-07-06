"""test_idle_run.py - foreground 跑 5 秒看 v2 究竟触不触发"""
import sys, os
sys.stdout.reconfigure(encoding='utf-8')

# 设置 stdout flush
import functools
print = functools.partial(print, flush=True)

# 把 heartbeat 改成"刚刷"的，确保 watchdog_alive=True
import json
from datetime import datetime, timezone, timedelta
SHANGHAI = timezone(timedelta(hours=8))
now = datetime.now(SHANGHAI).replace(tzinfo=None).isoformat()
with open(r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping', 'w', encoding='utf-8') as f:
    json.dump({'last_ping': now + '+08:00', 'pid': 99999, 'uptime_count': 999, 'first_ping': now}, f)
print(f'心跳已刷: {now}')

# 删 last_evolve_ts（让 last_evolve_age > 5）
if os.path.exists(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'):
    os.remove(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt')
print('last_evolve_ts.txt 已删')

# 清队列
import subprocess
subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" clear',
               shell=True, check=False)

# 跑 idle_evolve 5 秒
print('\n=== foreground 跑 idle_evolve 10 秒 ===')
import threading, time

# 改 sys.argv 让 main 跑
import importlib.util
spec = importlib.util.spec_from_file_location('idle_evolve', r'D:\OpenClaw\data\.openclaw\workspace\idle_evolve.py')
m = importlib.util.module_from_spec(spec)

# 但 main() 死循环，改成手动调用一次 check
def one_check():
    log = lambda msg: print(f'[LOG] {msg}', flush=True)
    
    HB_FILE = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
    LE_FILE = r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'
    
    # watchdog alive?
    try:
        with open(HB_FILE, 'r', encoding='utf-8') as f:
            d = json.load(f)
        last = datetime.fromisoformat(d['last_ping'])
        if last.tzinfo: last = last.replace(tzinfo=None)
        now2 = datetime.now(SHANGHAI).replace(tzinfo=None)
        age = (now2 - last).total_seconds()
        log(f'watchdog age: {age:.1f}s')
    except Exception as e:
        log(f'watchdog check err: {e}')
    
    # last_evolve
    if os.path.exists(LE_FILE):
        with open(LE_FILE, 'r', encoding='utf-8') as f:
            ts = f.read().strip()
        last = datetime.fromisoformat(ts)
        now2 = datetime.now(SHANGHAI).replace(tzinfo=None)
        age = (now2 - last).total_seconds() / 60
        log(f'last_evolve_age: {age:.1f} min')
    else:
        log('last_evolve_ts.txt 不存在 → age=999 min')
    
    log(f'判断: should_run={age_check()}')

def age_check():
    if not os.path.exists(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'):
        return True
    return False

one_check()

# 现在跑 idle_evolve 完整 main 看是否入队
print('\n=== 完整跑 8 秒 ===')
import subprocess as sp
r = sp.run('python D:\\OpenClaw\\data\\.openclaw\\workspace\\idle_evolve.py',
           shell=True, capture_output=True, text=True, encoding='utf-8',
           timeout=10)
print(f'\nstdout: {r.stdout[:2000]}')
print(f'\nstderr: {r.stderr[:2000]}')

print('\n=== 队列 ===')
r2 = sp.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
            shell=True, capture_output=True, text=True, encoding='utf-8')
print(r2.stdout)