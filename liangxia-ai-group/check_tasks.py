import json
import sys
sys.stdout.reconfigure(encoding='utf-8')
with open(r'D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group\tasks.json', encoding='utf-8-sig') as f:
    data = json.load(f)
for t in data.get('tasks', []):
    print(f"{t['id'][:12]} | {t.get('status')} | {t.get('message', '')[:50]}")
    if t.get('result'):
        result = t['result']
        print(f"  Result ({len(result)} chars):")
        print(result[:1500])
        print('---')
