"""调度器守护进程 v2
- 每 2 分钟检查 task_scheduler_v2 是否在跑
- 挂了自动重启
- 写入心跳日志
- 自己挂了会被 Windows 任务计划拉起
"""
import subprocess
import time
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
LOG = BASE / 'watchdog.log'
SCHEDULER = 'task_scheduler_v2.py'
PYTHON = 'python.exe'

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def is_scheduler_alive():
    try:
        r = subprocess.run(['wmic', 'process', 'where', f'name="{PYTHON}"', 'get', 'ProcessId,CommandLine', '/format:list'],
            capture_output=True, text=True, timeout=10)
        # 找 task_scheduler_v2.py 进程
        if SCHEDULER in r.stdout:
            # 提取 PID
            import re
            pids = re.findall(r'ProcessId=(\d+).*?CommandLine=(.+)', r.stdout, re.DOTALL)
            for pid, cmd in pids:
                if SCHEDULER in cmd:
                    return True, pid
        return False, None
    except: return False, None

def main():
    log('=== 调度器守护进程启动 ===')
    while True:
        alive, pid = is_scheduler_alive()
        if not alive:
            log(f'!! 调度器挂了, 立即重启 !!')
            try:
                subprocess.Popen(
                    [PYTHON, '-u', str(BASE / SCHEDULER)],
                    stdout=open(BASE / 'sched-v2-out.log', 'a', encoding='utf-8-sig'),
                    stderr=open(BASE / 'sched-v2-err.log', 'a', encoding='utf-8-sig'),
                )
                log('调度器已重启')
            except Exception as e:
                log(f'重启失败: {e}')
        else:
            if int(time.time()) % 300 < 120:  # 5分钟只打一次
                log(f'OK 调度器 PID={pid} 健康')
        time.sleep(120)  # 2分钟检查

if __name__ == '__main__':
    main()
