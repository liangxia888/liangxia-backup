"""diag_idle.py - 诊断 idle_evolve 为什么不干活"""
import os, json, subprocess, sys
from datetime import datetime, timezone, timedelta
sys.stdout.reconfigure(encoding='utf-8')

SHANGHAI = timezone(timedelta(hours=8))

# 1. last_boss_msg.txt 时间
last_msg_file = r'D:\OpenClaw\data\.openclaw\runtime\last_boss_msg.txt'
if os.path.exists(last_msg_file):
    with open(last_msg_file, 'r', encoding='utf-8') as f:
        ts = f.read().strip()
    last = datetime.fromisoformat(ts)
    now = datetime.now(SHANGHAI).replace(tzinfo=None)
    age = (now - last).total_seconds() / 60
    print(f'last_boss_msg.txt: {ts} (已 {age:.1f} 分钟前)')
else:
    print('last_boss_msg.txt: 不存在！')

# 2. 队列
r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                   shell=True, capture_output=True, text=True, encoding='utf-8',
                   errors='replace', timeout=5)
print('\n=== task_queue ===')
print(r.stdout)

# 3. idle_evolve 日志
log = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.out'
err = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.err'
print(f'\n=== idle_evolve.out (size: {os.path.getsize(log) if os.path.exists(log) else 0}) ===')
if os.path.exists(log):
    print(open(log, 'r', encoding='utf-8').read())
print(f'\n=== idle_evolve.err (size: {os.path.getsize(err) if os.path.exists(err) else 0}) ===')
if os.path.exists(err):
    print(open(err, 'r', encoding='utf-8').read())

# 4. evolved_topics
ev = r'D:\OpenClaw\data\.openclaw\runtime\evolved_topics.json'
print(f'\n=== evolved_topics ===')
if os.path.exists(ev):
    print(open(ev, 'r', encoding='utf-8').read())

# 5. 现在时间
print(f'\n现在: {datetime.now(SHANGHAI)}')