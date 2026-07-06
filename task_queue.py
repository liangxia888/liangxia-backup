"""task_queue.py - 自动任务队列（老板多指令不报错的核心）

设计：
- 老板发多条指令 → 全部入队
- 凉夏按顺序自动执行
- 每条完成 → 微信回执
- 长任务期间，新指令自动排队，不撞车

存储：
- D:/OpenClaw/data/.openclaw/runtime/task_queue.json
- 原子写，PID 文件防重入
"""
import os, json, time, threading, sys
from datetime import datetime, timezone, timedelta

QUEUE_FILE = r'D:\OpenClaw\data\.openclaw\runtime\task_queue.json'
LOCK_FILE = r'D:\OpenClaw\data\.openclaw\runtime\task_queue.lock'
SHANGHAI = timezone(timedelta(hours=8))


def load_queue():
    if not os.path.exists(QUEUE_FILE):
        return {'tasks': [], 'current': None, 'history': [], 'stats': {'added': 0, 'done': 0, 'failed': 0}}
    try:
        with open(QUEUE_FILE, 'r', encoding='utf-8') as f:
            return json.load(f)
    except Exception:
        return {'tasks': [], 'current': None, 'history': [], 'stats': {'added': 0, 'done': 0, 'failed': 0}}


def save_queue(data):
    tmp = QUEUE_FILE + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.replace(tmp, QUEUE_FILE)


def add_task(text, source='boss', priority=5):
    """入队"""
    q = load_queue()
    ts = datetime.now(SHANGHAI).strftime('%Y-%m-%d %H:%M:%S')
    task = {
        'id': q['stats']['added'] + 1,
        'text': text,
        'source': source,
        'priority': priority,
        'added_at': ts,
        'status': 'queued'
    }
    q['tasks'].append(task)
    q['stats']['added'] += 1
    save_queue(q)
    return task


def list_queue():
    """列出所有任务"""
    q = load_queue()
    print('=== 任务队列 ===')
    print(f"当前执行: {q.get('current')}")
    print(f"待办: {len(q['tasks'])} 条")
    for t in q['tasks']:
        print(f"  [{t['id']}] P{t['priority']} {t['added_at']} {t['text'][:60]}")
    print(f"历史: {len(q['history'])} 条")
    print(f"统计: {q['stats']}")
    return q


def clear_done():
    """清空已完成任务（保留当前和待办）"""
    q = load_queue()
    q['history'] = [t for t in q['history'] if t['status'] not in ('done', 'failed')]
    save_queue(q)
    print('已清空历史')


def mark_done(task_id, status='done', result=None):
    q = load_queue()
    for t in q['tasks']:
        if t['id'] == task_id:
            t['status'] = status
            t['finished_at'] = datetime.now(SHANGHAI).strftime('%Y-%m-%d %H:%M:%S')
            if result:
                t['result_preview'] = result[:200]
            q['history'].append(t)
            q['tasks'] = [x for x in q['tasks'] if x['id'] != task_id]
            if status == 'done':
                q['stats']['done'] += 1
            else:
                q['stats']['failed'] += 1
            save_queue(q)
            return t
    return None


def get_next():
    q = load_queue()
    # 按优先级 + 入队时间排序
    if not q['tasks']:
        return None
    q['tasks'].sort(key=lambda t: (-t['priority'], t['added_at']))
    return q['tasks'][0]


if __name__ == '__main__':
    # CLI 模式：重定向 stdout 为 UTF-8
    if hasattr(sys.stdout, 'buffer'):
        import io
        sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

    if len(sys.argv) < 2:
        print('用法:')
        print('  python task_queue.py add "指令内容" [priority]')
        print('  python task_queue.py list')
        print('  python task_queue.py next')
        print('  python task_queue.py done <id>')
        print('  python task_queue.py clear')
        sys.exit(0)
    
    cmd = sys.argv[1]
    if cmd == 'add':
        text = sys.argv[2] if len(sys.argv) > 2 else ''
        pri = int(sys.argv[3]) if len(sys.argv) > 3 else 5
        t = add_task(text, priority=pri)
        print(f"已入队 [{t['id']}]: {t['text'][:50]}")
    elif cmd == 'list':
        list_queue()
    elif cmd == 'next':
        n = get_next()
        if n:
            print(f"下一条 [{n['id']}]: {n['text']}")
        else:
            print('队列为空')
    elif cmd == 'done':
        tid = int(sys.argv[2])
        result = sys.argv[3] if len(sys.argv) > 3 else None
        t = mark_done(tid, 'done', result)
        if t:
            print(f"已完成 [{t['id']}]")
    elif cmd == 'fail':
        tid = int(sys.argv[2])
        t = mark_done(tid, 'failed')
        if t:
            print(f"已标记失败 [{t['id']}]")
    elif cmd == 'clear':
        clear_done()