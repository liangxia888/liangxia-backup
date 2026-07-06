"""restart_watchdog.py v2 - 用 VBScript 启动真正的后台"""
import subprocess, sys, time, os
sys.stdout.reconfigure(encoding='utf-8')

def run(cmd):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       encoding='utf-8', errors='replace', timeout=30)
    return r.stdout + r.stderr

# 杀旧的
print('=== 杀旧 watchdog ===')
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*watchdog.py*\' -and $_.CommandLine -notlike \'*restart_watchdog*\' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"')
time.sleep(2)

# 写 VBS 启动器（彻底脱离父进程）
vbs = r'D:\OpenClaw\data\.openclaw\workspace\start_watchdog.vbs'
vbs_content = '''Set WshShell = CreateObject("WScript.Shell")
WshShell.Run chr(34) & "C:\\Users\\Administrator\\AppData\\Local\\Programs\\Python\\Python311\\pythonw.exe" & chr(34) & " " & chr(34) & "D:\\OpenClaw\\data\\.openclaw\\workspace\\watchdog.py" & chr(34), 0, False
'''
with open(vbs, 'w', encoding='utf-8') as f:
    f.write(vbs_content)
print(f'已写 {vbs}')

# 启动（双击 .vbs 等于无窗口启动）
subprocess.Popen(['wscript.exe', vbs], shell=False,
                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(3)

# 验证
ps2 = run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like \'*watchdog.py*\' -and $_.CommandLine -notlike \'*restart_watchdog*\' } | Select-Object ProcessId, CreationDate | Format-Table -AutoSize"')
print('新 watchdog 进程:')
print(ps2)

# 验证心跳
time.sleep(3)
import json
hb_file = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
if os.path.exists(hb_file):
    with open(hb_file, 'r', encoding='utf-8') as f:
        data = json.load(f)
    print(f'\n心跳: {data}')
    last = datetime.fromisoformat(data['last_ping'])
    if last.tzinfo:
        last = last.replace(tzinfo=None)
    age = (datetime.now() - last).total_seconds()
    print(f'心跳 age: {age:.1f}s')