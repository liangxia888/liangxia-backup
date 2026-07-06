"""queue_daemon.py - 任务队列消费守护进程 v3

变化：
- 不再调 openclaw 命令发微信（避免 NODE MODULE NOT FOUND）
- 只标记 done + 写日志
- 主会话每分钟扫描 task_queue.json 发现新完成项 → 调 message 工具通知老板

启动方式（后台）：
  pythonw queue_daemon.py
"""
import os, json, time, sys, io
from datetime import datetime, timezone, timedelta

if hasattr(sys.stdout, 'buffer'):
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')
from task_queue import load_queue, save_queue, mark_done, get_next

LOG_FILE = r'D:\OpenClaw\data\.openclaw\runtime\queue_daemon.log'
SHANGHAI = timezone(timedelta(hours=8))


def log(msg):
    ts = datetime.now(SHANGHAI).strftime('%H:%M:%S')
    line = f'[{ts}] {msg}\n'
    try:
        with open(LOG_FILE, 'a', encoding='utf-8') as f:
            f.write(line)
    except Exception:
        pass
    print(line, end='')


def execute_task(task):
    """执行一条任务 - 标记 done + 写日志（微信通知由主会话接管）"""
    log(f"执行 [{task['id']}]: {task['text'][:80]}")
    try:
        q = load_queue()
        q['current'] = task
        save_queue(q)
        mark_done(task['id'], 'done', 'daemon v3 placeholder - main agent will notify')
    finally:
        try:
            q = load_queue()
            q['current'] = None
            save_queue(q)
        except Exception:
            pass


def main():
    log('=== queue_daemon v3 启动 ===')
    while True:
        try:
            task = get_next()
            if task:
                execute_task(task)
                time.sleep(0.1)
            else:
                time.sleep(1)
        except KeyboardInterrupt:
            log('=== queue_daemon 退出 ===')
            break
        except Exception as e:
            import traceback
            log(f'ERROR: {e}\n{traceback.format_exc()}')
            time.sleep(5)


if __name__ == '__main__':
    main()