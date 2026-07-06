"""run_dbg.py - 直接跑 idle_evolve 6 秒看输出"""
import subprocess, time, sys, os
sys.stdout.reconfigure(encoding='utf-8')

# 清场
for p in [r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt']:
    if os.path.exists(p): os.remove(p)

# 杀掉旧的
r = subprocess.run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"',
                   shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace')

# 跑 8 秒
print('=== 跑 idle_evolve 8 秒 ===', flush=True)
p = subprocess.Popen(['python', '-u', r'D:\OpenClaw\data\.openclaw\workspace\idle_evolve.py'],
                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                     text=True, encoding='utf-8', errors='replace')

deadline = time.time() + 6
while time.time() < deadline:
    line = p.stdout.readline()
    if line:
        print(f'[OUT] {line}', end='', flush=True)
    else:
        time.sleep(0.2)

p.terminate()
try: p.wait(timeout=2)
except: p.kill()

# 再读剩余
try:
    remaining = p.stdout.read()
    if remaining:
        print(f'[REST] {remaining}', flush=True)
except: pass

print('\n=== 队列 ===')
r = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                   shell=True, capture_output=True, text=True, encoding='utf-8',
                   errors='replace', timeout=5)
print(r.stdout)