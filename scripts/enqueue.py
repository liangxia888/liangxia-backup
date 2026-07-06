# enqueue.py - 入队命令 (Python 写, 保证UTF-8)
import json, sys
from pathlib import Path
from datetime import datetime

cmd_type = sys.argv[1] if len(sys.argv) > 1 else 'screenshot'
params_str = sys.argv[2] if len(sys.argv) > 2 else '{}'

cmd = {
    'id': f'cmd-{datetime.now().strftime("%H%M%S")}',
    'type': cmd_type,
    'status': 'pending',
    'params': json.loads(params_str),
    'createdAt': datetime.now().isoformat()
}

f = Path(r'D:\OpenClaw\data\.openclaw\workspace\wechat-commands.json')
if f.exists():
    data = json.loads(f.read_text(encoding='utf-8-sig'))
else:
    data = {'commands': []}

data['commands'].append(cmd)
f.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding='utf-8-sig')
print(f'OK: {cmd["id"]} enqueued, type={cmd_type}')
