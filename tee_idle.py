"""tee_idle.py - 实时输出 idle_evolve 日志"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

# 清场
r = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace'
)

# 删 last_evolve + 清队列
for p in [r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt']:
    if os.path.exists(p):
        os.remove(p)
subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" clear',
               shell=True, check=False, capture_output=True)

print('=== foreground 跑 idle_evolve（实时 tee 输出）70 秒 ===', flush=True)

proc = subprocess.Popen(
    'python -u D:\\OpenClaw\\data\\.openclaw\\workspace\\idle_evolve.py',
    shell=True,
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
    text=True,
    encoding='utf-8',
    errors='replace',
    bufsize=0,
)

import threading
def reader():
    while True:
        line = proc.stdout.readline()
        if not line:
            break
        print(f'[IDLE] {line}', end='', flush=True)

t = threading.Thread(target=reader, daemon=True)
t.start()

# 等 70 秒
for i in range(14):
    time.sleep(5)
    # check queue
    r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                       shell=True, capture_output=True, text=True, encoding='utf-8',
                       errors='replace', timeout=5)
    out = r.stdout
    line = out.split('\n')[3] if '\n' in out else ''
    print(f'  t={(i+1)*5}s: {line.strip()}', flush=True)

proc.terminate()
try:
    proc.wait(timeout=3)
except subprocess.TimeoutExpired:
    proc.kill()