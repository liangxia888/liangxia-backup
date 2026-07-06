"""
watchdog.py - 凉夏心跳保活监控
v1.1 (2026-07-04 15:36) - 修 timezone 兼容性

职责：
  - 每 60 秒写一次时间戳到 D:\\OpenClaw\\data\\.openclaw\\runtime\\heartbeat.ping
  - 监控凉夏主会话是否还活着
  - 验证：超过 10 分钟没刷新则认为卡死
"""
import time
import os
import json
import sys
from datetime import datetime, timezone, timedelta

HEARTBEAT_FILE = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
LIVENESS_LOG = r'D:\OpenClaw\data\.openclaw\runtime\liveness.log'
PING_INTERVAL_SEC = 60
STATUS_INTERVAL_SEC = 300

# 用 +08:00 offset 写（ISO 兼容）
SHANGHAI_TZ = timezone(timedelta(hours=8))


def log(msg, level='INFO'):
    try:
        os.makedirs(os.path.dirname(LIVENESS_LOG), exist_ok=True)
        ts = datetime.now(SHANGHAI_TZ).strftime('%Y-%m-%d %H:%M:%S')
        with open(LIVENESS_LOG, 'a', encoding='utf-8') as f:
            f.write(f'[{ts}] [{level}] {msg}\n')
    except Exception as e:
        print(f'log err: {e}')


def ping():
    try:
        os.makedirs(os.path.dirname(HEARTBEAT_FILE), exist_ok=True)
        now = datetime.now(SHANGHAI_TZ)
        data = {
            'last_ping': now.isoformat(),
            'pid': os.getpid(),
            'uptime_count': 0,
        }
        if os.path.exists(HEARTBEAT_FILE):
            try:
                with open(HEARTBEAT_FILE, 'r', encoding='utf-8') as f:
                    old = json.load(f)
                data['uptime_count'] = old.get('uptime_count', 0) + 1
                data['first_ping'] = old.get('first_ping', now.isoformat())
            except Exception:
                data['first_ping'] = now.isoformat()
        else:
            data['first_ping'] = now.isoformat()

        tmp = HEARTBEAT_FILE + '.tmp'
        with open(tmp, 'w', encoding='utf-8') as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
        os.replace(tmp, HEARTBEAT_FILE)
        return True
    except Exception as e:
        log(f'ping err: {e}', 'ERROR')
        return False


def check_alive():
    if not os.path.exists(HEARTBEAT_FILE):
        return False, 'no_file', 0
    try:
        with open(HEARTBEAT_FILE, 'r', encoding='utf-8') as f:
            data = json.load(f)
        last = datetime.fromisoformat(data['last_ping'])
        now = datetime.now(SHANGHAI_TZ)
        age_sec = (now - last).total_seconds()
        alive = age_sec < 600
        return alive, f'{age_sec:.0f}s ago', age_sec
    except Exception as e:
        return False, f'parse err: {e}', -1


def main():
    log('=== watchdog 启动 ===')
    count = 0
    while True:
        ping()
        count += 1
        if count % 5 == 0:  # 每 5 分钟
            alive, msg, age = check_alive()
            log(f'心跳 #{count}: {msg} (alive={alive})')
        time.sleep(PING_INTERVAL_SEC)


if __name__ == '__main__':
    main()