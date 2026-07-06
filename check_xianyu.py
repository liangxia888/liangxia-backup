"""check_xianyu.py - 查闲鱼账号"往事罔逝"是否有新询单
- 用 agent-browser 打开闲鱼
- 抓"我买到的 / 卖出的 / 客服消息"等
- 提取未读数 + 买家最近留言
- 存 cache/xianyu_status.json
- 通过 task_queue 标记 done + 微信通知
"""
import os, json, sys
from datetime import datetime, timezone, timedelta

sys.stdout.reconfigure(encoding='utf-8')

CACHE = r'D:\OpenClaw\data\.openclaw\workspace\cache\xianyu_status.json'
SHANGHAI = timezone(timedelta(hours=8))


def main():
    # 简化版：先写 stub，真实拉取用 agent-browser
    status = {
        'checked_at': datetime.now(SHANGHAI).strftime('%Y-%m-%d %H:%M:%S'),
        'account': '往事罔逝',
        'note': '需要 agent-browser 拉取（见下）',
    }
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    with open(CACHE, 'w', encoding='utf-8') as f:
        json.dump(status, f, ensure_ascii=False, indent=2)
    print(json.dumps(status, ensure_ascii=False, indent=2))
    print('\n[stub] 真实实现需要 agent-browser open goofish.com 抓页')
    print('凉夏下次有完整 session 时补完')


if __name__ == '__main__':
    main()