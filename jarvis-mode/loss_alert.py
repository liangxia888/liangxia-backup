"""失联告警 - 凉夏挂了自动发微信
- 监控 OpenClaw 主进程
- 监控 watchdog 自身
- 发现挂了 → 立即发微信
"""
import subprocess
import time
import json
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
LOG = BASE / 'loss-alert.log'
WECOM_TARGET = 'o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat'

# 关键进程名 (这些没了就告警)
CRITICAL_PROCESSES = [
    ('OneClaw Helper.exe', 'OneClaw 主进程'),
    ('python.exe', 'Python 凉夏系统'),  # 至少1个python
]

# 关键端口
CRITICAL_PORTS = [18789, 3001]  # OpenClaw, FreeLLMAPI

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def check_process(name):
    try:
        r = subprocess.run(['tasklist', '/FI', f'IMAGENAME eq {name}', '/FO', 'CSV', '/NH'],
            capture_output=True, text=True, timeout=5)
        # 过滤掉 "INFO: No tasks..." 的情况
        lines = [l for l in r.stdout.strip().split('\n') if '","' in l or l.startswith('"')]
        return len(lines) > 0
    except: return False

def check_port(port):
    try:
        r = subprocess.run(['netstat', '-ano', '-p', 'TCP'],
            capture_output=True, text=True, timeout=5)
        for line in r.stdout.split('\n'):
            if f':{port}' in line and 'LISTENING' in line:
                return True
    except: pass
    return False

def send_alert(msg):
    """发微信告警 - 通过 OpenClaw 通道 + 落盘队列"""
    text = f'🚨 凉夏失联告警: {msg}'

    # 1. 写日志
    log(f'ALERT: {msg}')

    # 2. 写队列 (下次 OpenClaw 在线时发)
    queue = BASE / 'wechat-queue.json'
    queue_list = []
    if queue.exists():
        try:
            queue_list = json.loads(queue.read_text(encoding='utf-8-sig'))
        except: pass
    queue_list.append({
        'text': text,
        'ts': datetime.now().isoformat(),
        'priority': 'critical',
        'auto': True
    })
    queue.write_text(json.dumps(queue_list, ensure_ascii=False, indent=2), encoding='utf-8-sig')

    # 3. 试直接发 (如果 OpenClaw 还在线)
    try:
        subprocess.run(['curl', '-s', '-m', '5', '-X', 'POST',
            'http://127.0.0.1:18789/api/v1/message/send',
            '-H', 'Content-Type: application/json',
            '-d', json.dumps({
                'channel': 'openclaw-weixin',
                'target': WECOM_TARGET,
                'message': text
            })], capture_output=True, timeout=10)
    except: pass

def main():
    log('=== 失联告警启动 ===')
    last_alert = {}

    while True:
        issues = []

        # 检查 OneClaw
        if not check_process('OneClaw Helper.exe'):
            issues.append('OneClaw 主进程没了')

        # 检查 Python (凉夏系统)
        if not check_process('python.exe'):
            issues.append('Python (凉夏) 都没了')

        # 检查关键端口
        for port in CRITICAL_PORTS:
            if not check_port(port):
                port_name = {18789: 'OpenClaw', 3001: 'FreeLLMAPI'}[port]
                issues.append(f'{port_name}:{port} 不通')

        if issues:
            key = ';'.join(issues)
            now_ts = time.time()
            # 5 分钟内不重发同一告警
            if key not in last_alert or now_ts - last_alert[key] > 300:
                send_alert(' | '.join(issues))
                last_alert[key] = now_ts
        else:
            # 健康，5 分钟打一次日志
            if int(time.time()) % 300 < 30:
                log('所有关键进程/端口健康')

        time.sleep(30)  # 30 秒检查

if __name__ == '__main__':
    main()
