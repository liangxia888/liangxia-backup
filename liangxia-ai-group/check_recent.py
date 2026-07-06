import json
import sys
sys.stdout.reconfigure(encoding='utf-8')
with open(r'D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group\tasks.json', encoding='utf-8-sig') as f:
    data = json.load(f)
# 只看最近3个
tasks = data.get('tasks', [])[-3:]
for t in tasks:
    print(f"[{t['id'][:8]}] {t.get('status')} | {t.get('message','')[:50]}")
    if t.get('result'):
        r = t['result']
        print(f"  ({len(r)}字) {r[:200]}...")
        print()
