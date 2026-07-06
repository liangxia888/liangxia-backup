import json, subprocess
q = json.load(open(r'D:\OpenClaw\data\.openclaw\runtime\task_queue.json','r',encoding='utf-8'))
print(f"stats: {q['stats']}")
print(f"current: {q.get('current')}")
print(f"tasks: {len(q['tasks'])}")
r = subprocess.run(['tasklist','/FI','IMAGENAME eq python.exe'], capture_output=True, text=True)
print('---')
print('python processes:')
for line in r.stdout.split('\n'):
    if 'python' in line and 'INFO' not in line:
        print(' ', line.strip())
print('---')
print('recent 5 history:')
for h in q['history'][-5:]:
    text = h.get('text', '')[:50]
    print(f"  #{h['id']} {h.get('status')} {text}")
