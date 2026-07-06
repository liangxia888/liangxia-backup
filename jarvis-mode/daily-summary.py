"""每日对话知识库自动构建
每天 23:55 把今天对话的关键信息写入 知识库
"""
import json
import re
from datetime import datetime, timedelta
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace')
LOG = BASE / 'jarvis-mode' / 'daily-summary.log'
KB_DIR = BASE / 'knowledge-base'
KB_DIR.mkdir(exist_ok=True)
KB_FILE = KB_DIR / 'boss-preferences.md'

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')

def extract_preferences(text):
    """从对话提取老板的偏好"""
    prefs = []
    # 老板不要什么
    if '不要' in text or '别' in text or '不要' in text:
        m = re.findall(r'(不要[^。]{0,30})', text)
        prefs.extend([('不要', x) for x in m[:3]])
    # 老板要什么
    if '要' in text or '需要' in text or '要' in text:
        m = re.findall(r'(要[^。]{0,30})', text)
        prefs.extend([('要', x) for x in m[:3]])
    return prefs

def main():
    log('daily-summary started')
    # 读今天的对话 (从 chat logs)
    today = datetime.now().strftime('%Y-%m-%d')
    summary_file = BASE / 'jarvis-mode' / f'dialog-{today}.md'

    if not summary_file.exists():
        log(f'no dialog file for {today}')
        return

    content = summary_file.read_text(encoding='utf-8-sig')

    # 提取偏好
    prefs = extract_preferences(content)
    if prefs:
        # 追加到知识库
        with open(KB_FILE, 'a', encoding='utf-8-sig') as f:
            f.write(f'\n## {today}\n')
            for kind, p in prefs:
                f.write(f'- {kind}: {p}\n')
        log(f'wrote {len(prefs)} preferences to {KB_FILE}')

if __name__ == '__main__':
    main()
