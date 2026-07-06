"""test_watchdog_run.py - 同步测试 watchdog 能否跑起来"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

# 先在 foreground 跑 5 秒看是否报错
proc = subprocess.Popen(
    ['C:\\Users\\Administrator\\AppData\\Local\\Programs\\Python\\Python311\\pythonw.exe',
     r'D:\OpenClaw\data\.openclaw\workspace\watchdog.py'],
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE
)
print(f'Foreground 启动 PID: {proc.pid}')

# 8 秒后杀掉看输出
time.sleep(8)
proc.terminate()
try:
    out, err = proc.communicate(timeout=3)
    print(f'STDOUT: {out.decode("utf-8", errors="replace")}')
    print(f'STDERR: {err.decode("utf-8", errors="replace")}')
except Exception as e:
    print(f'comm err: {e}')
    proc.kill()

# 看心跳
print('\n=== 心跳 ===')
hb = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
if os.path.exists(hb):
    import json
    with open(hb, 'r', encoding='utf-8') as f:
        d = json.load(f)
    print(json.dumps(d, ensure_ascii=False, indent=2))

# 看 watchdog 是否还活着
print('\n=== 查 pythonw 进程 ===')
ps = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.Name -eq \'pythonw.exe\' -and $_.CommandLine -like \'*watchdog*\' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=10
)
print(ps.stdout)