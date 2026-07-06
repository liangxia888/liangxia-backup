"""smoke_idle.py - 验证 idle_evolve 每一步是否报错"""
import sys
sys.stdout.reconfigure(encoding='utf-8')

# 强制无缓冲
import functools
print = functools.partial(print, flush=True)

print('Step 1: import 基础')
from datetime import datetime, timezone, timedelta
SHANGHAI = timezone(timedelta(hours=8))
print('Step 2: import task_queue')
sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')
try:
    from task_queue import add_task, load_queue, mark_done
    print('  OK')
except Exception as e:
    print(f'  ERR: {e}')
    sys.exit(1)

print('Step 3: 测试 is_watchdog_alive 等函数...')
sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')

# 直接 inline 跑 main
import os, time, json, random

# ... 复制 main 函数
print('Step 4: 模拟 main 第一次循环')
last_evolve_age_min = 999  # 文件不存在

is_alive = False
try:
    HB_FILE = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
    with open(HB_FILE, 'r', encoding='utf-8') as f:
        data = json.load(f)
    last = datetime.fromisoformat(data['last_ping'])
    if last.tzinfo: last = last.replace(tzinfo=None)
    now = datetime.now(SHANGHAI).replace(tzinfo=None)
    age = (now - last).total_seconds()
    is_alive = age < 3600
    print(f'  watchdog age={age:.1f}s alive={is_alive}')
except Exception as e:
    print(f'  watchdog check ERR: {e}')

q = load_queue()
queue_len = len(q['tasks'])
print(f'  queue_len={queue_len}')
print(f'  should_run: alive={is_alive} queue_len==0={queue_len==0} age>=5={last_evolve_age_min>=5}')

print('\nStep 5: 调 add_task')
try:
    add_task('[TEST] smoke_idle 测试', priority=4)
    print('  OK')
except Exception as e:
    print(f'  ERR: {e}')

print('\nStep 6: 再看队列')
r = __import__('subprocess').run('python D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py list',
                                shell=True, capture_output=True, text=True, encoding='utf-8')
print(r.stdout)