import json
import sys
from pathlib import Path
from datetime import datetime
from uuid import uuid4

TASKS = Path(r'D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group\tasks.json')

task_type = sys.argv[1] if len(sys.argv) > 1 else 'auto'
message = sys.argv[2] if len(sys.argv) > 2 else '测试任务'

task = {
    'id': f'task-{uuid4().hex[:8]}',
    'type': task_type,
    'message': message,
    'status': 'pending',
    'createdAt': datetime.now().isoformat()
}

if TASKS.exists():
    data = json.loads(TASKS.read_text(encoding='utf-8-sig'))
else:
    data = {'tasks': []}

data['tasks'].append(task)
TASKS.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding='utf-8-sig')
print(f'OK: {task["id"]} type={task_type} queued')
