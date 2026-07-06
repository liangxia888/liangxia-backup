"""stamp_boss_msg.py - 老板消息戳记器

职责：
- 每次收到老板消息 → 立即更新 last_boss_msg.txt
- 防止 idle_evolve 误判"老板很久没说话"

用法：
- 在 webhook / 消息接收处调用 stamp()
- 或 cron 每分钟检查新消息（兜底）
"""
import os
from datetime import datetime, timezone, timedelta

LAST_BOSS = r'D:\OpenClaw\data\.openclaw\runtime\last_boss_msg.txt'
SHANGHAI = timezone(timedelta(hours=8))


def stamp():
    """更新 last_boss_msg.txt 为现在"""
    os.makedirs(os.path.dirname(LAST_BOSS), exist_ok=True)
    now = datetime.now(SHANGHAI).replace(tzinfo=None).isoformat()
    tmp = LAST_BOSS + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        f.write(now)
    os.replace(tmp, LAST_BOSS)
    return now


if __name__ == '__main__':
    print(stamp())