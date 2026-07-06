"""foreground_idle.py - 直接跑 idle_evolve 看 print 输出"""
import sys, os, subprocess
sys.stdout.reconfigure(encoding='utf-8')

# 先杀掉所有 idle_evolve
r = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*idle_evolve*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace'
)

# 删 last_evolve
if os.path.exists(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'):
    os.remove(r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt')

# 清队列
subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" clear',
               shell=True, check=False)

# 直接跑 idle_evolve.main 看输出
print('=== 跑 idle_evolve 25 秒 ===', flush=True)
r = subprocess.run(
    'python D:\\OpenClaw\\data\\.openclaw\\workspace\\idle_evolve.py',
    shell=True, capture_output=True, text=True, encoding='utf-8',
    timeout=25
)
print(f'\n=== STDOUT ===\n{r.stdout[:3000]}')
print(f'\n=== STDERR ===\n{r.stderr[:3000]}')
print(f'rc={r.returncode}')

# 看队列
r2 = subprocess.run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list',
                    shell=True, capture_output=True, text=True, encoding='utf-8')
print(f'\n=== 队列 ===\n{r2.stdout}')