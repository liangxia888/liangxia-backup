"""整点保命器 v2 - 独立进程
- 不依赖 OpenClaw 会话
- 不被任何任务挤掉
- HH:00 准点发微信
- 即使电脑锁屏也跑（后台常驻）
"""
import time
import json
import requests
import subprocess
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
LOG = BASE / 'hourly-guard.log'
REPORT_DIR = BASE / 'hourly-reports'
REPORT_DIR.mkdir(exist_ok=True)
WECOM_TARGET = 'o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat'

LAST_SENT_FILE = BASE / 'hourly-guard-state.json'

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def load_state():
    if LAST_SENT_FILE.exists():
        try:
            return json.loads(LAST_SENT_FILE.read_text(encoding='utf-8-sig'))
        except: pass
    return {'last_sent_hour': None}

def save_state(s):
    LAST_SENT_FILE.write_text(json.dumps(s, ensure_ascii=False, indent=2), encoding='utf-8-sig')

def build_report():
    """构建整点汇报 - 智能汇总最近1小时"""
    now = datetime.now()
    hour_ago = now - timedelta(hours=1)
    items = []

    # 1. 检查 watchdog 状态
    alert_log = BASE / 'watchdog-alerts.log'
    if alert_log.exists():
        recent = [l for l in alert_log.read_text(encoding='utf-8-sig').split('\n')
                  if l and hour_ago.strftime('%Y-%m-%d %H') in l]
        if recent:
            items.append(f'⚠️ 告警: {len(recent)} 条')

    # 2. 检查夜间任务进度
    tasks_json = BASE / 'night-tasks.json'
    if tasks_json.exists():
        tasks = json.loads(tasks_json.read_text(encoding='utf-8-sig'))
        done = sum(1 for t in tasks if (BASE / f'{t["id"]}.log').exists()
                   and (BASE / f'{t["id"]}.log').stat().st_size > 100)
        items.append(f'夜间任务 {done}/{len(tasks)} 完成')

    # 3. 检查 watchdog v2 状态
    wd_log = BASE / 'watchdog-v2.log'
    if wd_log.exists():
        alive = 'watchdog 在跑' if 'OK' in wd_log.read_text(encoding='utf-8-sig')[-500:] else 'watchdog 异常'
        items.append(alive)

    # 4. 检查关键进程
    r = subprocess.run(['tasklist', '/FI', 'IMAGENAME eq python.exe', '/FO', 'CSV', '/NH'],
        capture_output=True, text=True, timeout=5)
    py_count = r.stdout.count('python.exe')
    items.append(f'Python 进程: {py_count} 个')

    if not items:
        items.append('本小时无重要事件')

    return items

from datetime import timedelta

def send_wechat(text):
    """通过 OpenClaw message 通道"""
    try:
        # 尝试 1: 调用 message 工具
        r = subprocess.run(['curl', '-s', '-X', 'POST',
            'http://127.0.0.1:18789/api/v1/message/send',
            '-H', 'Content-Type: application/json',
            '-d', json.dumps({
                'channel': 'openclaw-weixin',
                'target': WECOM_TARGET,
                'message': text
            })], capture_output=True, text=True, timeout=10)
        if r.returncode == 0 and r.stdout:
            return True, f'API: {r.stdout[:100]}'
    except Exception as e:
        pass

    # 尝试 2: 写入待发队列
    queue = BASE / 'wechat-queue.json'
    queue_list = []
    if queue.exists():
        try:
            queue_list = json.loads(queue.read_text(encoding='utf-8-sig'))
        except: pass
    queue_list.append({'text': text, 'ts': datetime.now().isoformat()})
    queue.write_text(json.dumps(queue_list, ensure_ascii=False, indent=2), encoding='utf-8-sig')
    return False, 'queued'

def main():
    log('=== 整点保命器 v2 启动 ===')
    state = load_state()

    while True:
        now = datetime.now()
        hour_key = now.strftime('%Y%m%d%H')

        # 整点触发
        if now.minute == 0 and now.second < 30:
            if state.get('last_sent_hour') != hour_key:
                # 构建汇报
                items = build_report()
                text = f'⏰ {now.strftime("%H:00")} 整点汇报\n\n' + '\n'.join(f'  • {i}' for i in items)
                ok, info = send_wechat(text)
                log(f'发送结果: {ok} {info}')
                state['last_sent_hour'] = hour_key
                save_state(state)
            time.sleep(30)  # 整点窗口期内不再触发
        else:
            time.sleep(10)  # 非整点 10 秒检查

if __name__ == '__main__':
    main()
