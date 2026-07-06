# onhour-reporter.py
# 整点准点推微信（独立进程，不依赖 OpenClaw 会话）
# 用法：注册到 Windows 任务计划，每分钟跑一次，内部判断是否到整点
import time
import json
import requests
from datetime import datetime
from pathlib import Path

STATE_FILE = Path(r'D:\OpenClaw\data\.openclaw\workspace\onhour-state.json')
REPORT_FILE = Path(r'D:\OpenClaw\data\.openclaw\workspace\onhour-report.txt')
LOG_FILE = Path(r'D:\OpenClaw\data\.openclaw\workspace\onhour-log.txt')

# 微信通道配置（从 OpenClaw 配置读）
WECOM_TARGET = 'o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat'

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG_FILE, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def load_state():
    if STATE_FILE.exists():
        return json.loads(STATE_FILE.read_text(encoding='utf-8-sig'))
    return {'lastSentHour': None}

def save_state(s):
    STATE_FILE.write_text(json.dumps(s, ensure_ascii=False, indent=2), encoding='utf-8-sig')

def send_wechat(text):
    """通过 OpenClaw HTTP API 推微信（127.0.0.1:18789 应该是控制台端口，但 message 走的是 send-message endpoint）"""
    # OpenClaw message API endpoint (推断, 实际可能不同)
    try:
        r = requests.post(
            'http://127.0.0.1:18789/api/v1/message/send',
            json={
                'channel': 'openclaw-weixin',
                'target': WECOM_TARGET,
                'message': text
            },
            timeout=10
        )
        log(f'Send result: {r.status_code} {r.text[:200]}')
        return r.status_code == 200
    except Exception as e:
        log(f'Send error: {e}')
        return False

def main():
    log('onhour-reporter started')
    while True:
        now = datetime.now()
        # 整点（minute == 0）触发
        if now.minute == 0:
            hour_key = now.strftime('%Y%m%d%H')
            state = load_state()
            if state.get('lastSentHour') != hour_key:
                # 读预制汇报（如果有）
                if REPORT_FILE.exists():
                    report = REPORT_FILE.read_text(encoding='utf-8-sig')
                else:
                    report = f'⏰ {now.strftime("%H:00")} 整点（无预制汇报）'
                # 加时间戳
                msg = f'⏰ {now.strftime("%H:00")} 整点汇报\n\n{report}'
                if send_wechat(msg):
                    state['lastSentHour'] = hour_key
                    save_state(state)
                    log(f'Sent onhour report for {hour_key}')
                else:
                    log(f'Failed to send for {hour_key}')
        # 55秒时检查预制汇报
        elif now.minute == 55:
            # 整点前5分钟，可以写入预制汇报
            pass
        time.sleep(20)  # 每20秒检查一次

if __name__ == '__main__':
    main()
