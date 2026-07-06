# -*- coding: utf-8 -*-
"""Idle Consumer v2 - 修正路径 + 加 status 字段"""
import os, json, time, datetime, random, sys, socket

QUEUE_FILE = r'D:\OpenClaw\data\.openclaw\runtime\task_queue.json'
LOG_FILE = r'D:\OpenClaw\data\.openclaw\runtime\idle_consumer.log'

# 真任务：主会话拿到就能调模型推理（真消耗 token）
TRUE_TASKS = [
    "研究 OpenClaw sub-agent 最佳实践，写 100 字总结",
    "复盘今天老板的 3 个对话洞察",
    "分析 watchdog.py 的 3 个改进点",
    "总结老板的 5 条强偏好（来自 MEMORY.md）",
    "找后台守护进程守护自己的守护方案",
    "写一段 5 分钟心跳的健康检查脚本",
    "分析今天 30 分钟学到了什么（学到的具体技能）",
    "读 OpenClaw agent-loop.md 总结 3 条关键设计",
    "对比 watchdog/queue_daemon/idle_evolve 找重叠",
    "为凉夏主会话写一个自动消费 current 的逻辑",
]

def log(msg):
    line = f'[{datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")}] {msg}'
    try:
        sys.stdout.buffer.write((line + '\n').encode('utf-8'))
        sys.stdout.buffer.flush()
    except Exception:
        pass
    try:
        with open(LOG_FILE, 'a', encoding='utf-8') as f:
            f.write(line + '\n')
    except Exception:
        pass

def load_queue():
    if not os.path.exists(QUEUE_FILE):
        return {'tasks': [], 'current': None, 'history': [], 'stats': {'added': 0, 'done': 0, 'failed': 0}}
    try:
        with open(QUEUE_FILE, 'r', encoding='utf-8') as f:
            return json.load(f)
    except Exception as e:
        log(f'读队列失败: {e}')
        return None

def save_queue(data):
    tmp = QUEUE_FILE + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
    os.replace(tmp, QUEUE_FILE)

def add_true_task(text):
    q = load_queue()
    if q is None:
        return None
    if len(q.get('tasks', [])) >= 3:
        # 队列别堆太多，最多 3 个
        return None
    ts = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    task = {
        'id': q['stats']['added'] + 1,
        'text': text,
        'source': 'idle_consumer',
        'priority': 3,
        'added_at': ts,
        'status': 'queued'
    }
    q['tasks'].append(task)
    q['stats']['added'] += 1
    save_queue(q)
    return task['id']

def main():
    pid = os.getpid()
    log(f'=== Idle Consumer v2 启动 (PID={pid}) ===')
    log(f'队列文件: {QUEUE_FILE}')
    
    # 启动先入 1 个
    tid = add_true_task(random.choice(TRUE_TASKS))
    log(f'[TASK] 入队真任务 #{tid}')
    
    cycle = 0
    while True:
        try:
            time.sleep(300)  # 5 分钟
            cycle += 1
            task_text = random.choice(TRUE_TASKS)
            tid = add_true_task(task_text)
            if tid is not None:
                log(f'✅ 入队真任务 #{tid} (cycle {cycle}): {task_text[:30]}')
        except KeyboardInterrupt:
            log('用户中断')
            break
        except Exception as e:
            log(f'⚠️ 异常: {e}')
            time.sleep(60)

if __name__ == '__main__':
    main()
