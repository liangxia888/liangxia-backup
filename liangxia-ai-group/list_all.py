import json
import sys
sys.stdout.reconfigure(encoding='utf-8')
with open(r'D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group\tasks.json', encoding='utf-8-sig') as f:
    data = json.load(f)
print(f"Total: {len(data.get('tasks', []))}")
for t in data.get('tasks', []):
    mid = t['id'][:8]
    st = t.get('status', '?')
    msg = t.get('message', '')[:50]
    print(f"[{mid}] {st:8s} | {msg}")
