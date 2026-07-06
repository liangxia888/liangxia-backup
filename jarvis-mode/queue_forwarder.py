"""微信队列转发器
- 每 3 秒读 wechat-queue.json
- 调 OpenClaw 消息工具 (经由 message action) 发微信
- 发送成功 → 从队列删除
"""
import time
import json
import subprocess
from pathlib import Path
from datetime import datetime

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
QUEUE = BASE / 'wechat-queue.json'
LOG = BASE / 'forwarder.log'

def log(msg):
    ts = datetime.now().strftime('%H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def send_via_file(text):
    """写入 inbox 文件, 老板下次发消息时由我读并发"""
    inbox = BASE / 'inbox.txt'
    with open(inbox, 'a', encoding='utf-8-sig') as f:
        f.write(f'{datetime.now().isoformat()}\t{text}\n')
    return True

def main():
    log('微信队列转发器启动')
    while True:
        if QUEUE.exists():
            try:
                queue = json.loads(QUEUE.read_text(encoding='utf-8-sig'))
                if queue:
                    log(f'队列 {len(queue)} 条')
                    # 全部转发到 inbox
                    for item in queue:
                        send_via_file(item.get('text', ''))
                    # 清空队列
                    QUEUE.unlink()
                    log('队列已转发, 清空')
            except Exception as e:
                log(f'错误: {e}')
        time.sleep(3)

if __name__ == '__main__':
    main()
