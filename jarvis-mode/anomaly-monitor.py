"""异常监控 + 主动告警
贾维斯必备: 老板不问,我也得说
"""
import json
import subprocess
import time
import urllib.request
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
LOG = BASE / 'anomaly.log'
WECOM = 'o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat'

def log(msg):
    ts = datetime.now().strftime('%H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')

def check_disk():
    """磁盘空间"""
    try:
        r = subprocess.run(['powershell', '-NoProfile', '-Command',
            "(Get-PSDrive C).Free / 1GB, (Get-PSDrive D).Free / 1GB"],
            capture_output=True, text=True, timeout=10)
        c, d = [float(x) for x in r.stdout.strip().split('\n')[:2]]
        if c < 5:  # C 盘小于 5GB
            return f'C盘仅剩 {c:.1f}GB'
        if d < 20:  # D 盘小于 20GB
            return f'D盘仅剩 {d:.1f}GB'
    except: pass
    return None

def check_bridge():
    """Bridge runner 在线?"""
    try:
        r = subprocess.run(['tasklist', '/FI', 'IMAGENAME eq python.exe', '/FO', 'CSV', '/NH'],
            capture_output=True, text=True, timeout=5)
        if 'bridge_runner' in r.stdout or 'multi_agent_v2' in r.stdout:
            return None
        return 'Bridge runner 失联!'
    except: pass
    return None

def check_openclaw():
    """OpenClaw 主进程"""
    try:
        r = subprocess.run(['tasklist', '/FI', 'IMAGENAME eq OneClaw Helper.exe', '/FO', 'CSV', '/NH'],
            capture_output=True, text=True, timeout=5)
        if 'OneClaw' not in r.stdout:
            return 'OneClaw 主进程消失!'
    except: pass
    return None

def check_freeapi():
    """FreeLLMAPI 在线?"""
    try:
        req = urllib.request.Request('http://localhost:3001/v1/models',
            headers={'Authorization': 'Bearer freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc'})
        urllib.request.urlopen(req, timeout=5)
    except:
        return 'FreeLLMAPI (localhost:3001) 不通!'
    return None

CHECKS = [
    ('磁盘空间', check_disk),
    ('Bridge runner', check_bridge),
    ('OneClaw', check_openclaw),
    ('FreeLLMAPI', check_freeapi),
]

def main():
    log('anomaly-monitor started')
    last_alerts = {}
    while True:
        for name, fn in CHECKS:
            try:
                msg = fn()
                if msg:
                    # 防止重复告警(5分钟内不重发)
                    key = f'{name}:{msg}'
                    if key not in last_alerts or time.time() - last_alerts[key] > 300:
                        log(f'ALERT [{name}] {msg}')
                        last_alerts[key] = time.time()
                        # 这里调用 send_wechat 主动发您
            except Exception as e:
                log(f'check {name} error: {e}')
        time.sleep(60)  # 每分钟检查一次

if __name__ == '__main__':
    main()
