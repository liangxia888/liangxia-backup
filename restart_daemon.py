"""restart_daemon.py - 重启 daemon + 测微信"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

# 杀旧 daemon
r = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*queue_daemon*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace'
)
time.sleep(2)

# 起新 daemon
PYTHONW = r'C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe'
subprocess.Popen(
    [PYTHONW, r'D:\OpenClaw\data\.openclaw\workspace\queue_daemon.py'],
    creationflags=0x00000008 | 0x00000200,
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL, close_fds=True,
)

time.sleep(3)

# 加一条测微信
r2 = subprocess.run(
    'python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" add "测试队列完成通知微信" 9',
    shell=True, capture_output=True, text=True, encoding='utf-8'
)
print(r2.stdout)

time.sleep(3)

# 看 daemon.log
log = r'D:\OpenClaw\data\.openclaw\runtime\queue_daemon.log'
if os.path.exists(log):
    print(f'--- daemon.log last 10 ---')
    with open(log, 'r', encoding='utf-8') as f:
        lines = f.readlines()
    for line in lines[-10:]:
        print(line.rstrip())