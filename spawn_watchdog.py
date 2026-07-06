"""spawn_watchdog.py - 用 subprocess.Popen 起 watchdog 真后台"""
import subprocess, time, os, sys
sys.stdout.reconfigure(encoding='utf-8')

PYTHONW = r'C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe'
SCRIPT = r'D:\OpenClaw\data\.openclaw\workspace\watchdog.py'

# 用 DETACHED_PROCESS + CREATE_NEW_PROCESS_GROUP
import subprocess
proc = subprocess.Popen(
    [PYTHONW, SCRIPT],
    creationflags=0x00000008 | 0x00000200,  # DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP
    stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL,
    stdin=subprocess.DEVNULL,
    close_fds=True,
)
print(f'Popen PID: {proc.pid}')
time.sleep(4)

# 看是否真活着
ps = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.Name -eq \'pythonw.exe\' -and $_.CommandLine -like \'*watchdog*\' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=10
)
print('watchdog 进程:')
print(ps.stdout)

# 心跳
import json
hb = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
if os.path.exists(hb):
    with open(hb, 'r', encoding='utf-8') as f:
        d = json.load(f)
    from datetime import datetime, timezone, timedelta
    last = datetime.fromisoformat(d['last_ping'])
    now = datetime.now(timezone(timedelta(hours=8)))
    age = (now - last).total_seconds()
    print(f'心跳: pid={d["pid"]} uptime={d["uptime_count"]} age={age:.1f}s')