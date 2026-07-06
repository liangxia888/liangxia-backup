"""repro_hang.py - 复现 idle_evolve 的 add_task hang"""
import sys, time, os
sys.stdout.reconfigure(encoding='utf-8')

print('Step 1: 准备队列文件', flush=True)
QUEUE_FILE = r'D:\OpenClaw\data\.openclaw\runtime\task_queue.json'
if not os.path.exists(QUEUE_FILE):
    import json
    with open(QUEUE_FILE, 'w', encoding='utf-8') as f:
        json.dump({'tasks': [], 'current': None, 'history': [], 'stats': {'added': 0, 'done': 0, 'failed': 0}}, f)
    print('  新建空队列')
else:
    print('  队列已存在')

# 模拟 idle_evolve 的 add_task 调用
print('\nStep 2: import add_task', flush=True)
sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')

# 不用 from task_queue import — 自定义 sys.path 然后直接调用
import task_queue
print(f'  task_queue module loaded: {task_queue.__file__}')

print('\nStep 3: 调 add_task', flush=True)
try:
    t = task_queue.add_task('[REPRO] 测试 add_task 是否 hang', priority=4)
    print(f'  OK, got task: {t}')
except Exception as e:
    import traceback
    print(f'  ERR: {e}')
    print(traceback.format_exc())

print('\nStep 4: 看队列', flush=True)
import subprocess
r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                   shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace')
print(r.stdout)

print('\n完成', flush=True)