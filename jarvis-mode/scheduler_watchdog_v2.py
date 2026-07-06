"""调度器守护 v2 - 看产出不只是看进程
- 每 2 分钟检查调度器
- 每 10 分钟检查任务产出（实际文件/日志）
- 任务空跑告警
"""
import subprocess
import time
import json
from datetime import datetime, timedelta
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
LOG = BASE / 'watchdog-v2.log'
ALERT_LOG = BASE / 'watchdog-alerts.log'
TASKS_JSON = BASE / 'night-tasks.json'

WECOM_TARGET = 'o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat'

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def alert(msg):
    """告警 - 写到专用日志 + 后续可接微信"""
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(ALERT_LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] ALERT: {msg}\n')
    log(f'ALERT: {msg}')

def is_scheduler_alive():
    """检查调度器进程"""
    try:
        r = subprocess.run(['wmic', 'process', 'where', 'name="python.exe"', 'get', 'ProcessId,CommandLine', '/format:list'],
            capture_output=True, text=True, timeout=10)
        if 'task_scheduler_v2' in r.stdout:
            import re
            pids = re.findall(r'ProcessId=(\d+)', r.stdout)
            return True, pids
    except: pass
    return False, []

def check_task_outputs():
    """检查任务实际产出 - 防空跑"""
    if not TASKS_JSON.exists():
        return []

    tasks = json.loads(TASKS_JSON.read_text(encoding='utf-8-sig'))
    issues = []
    now = datetime.now()
    for t in tasks:
        tid = t['id']
        target_time = datetime.strptime(t['time'], '%H:%M').replace(
            year=now.year, month=now.month, day=now.day
        )

        # 如果目标时间已过 1 小时还没产出 = 空跑
        if now < target_time + timedelta(hours=1):
            continue

        # 检查实际产出
        log_file = BASE / f'{tid}.log'
        out_file = BASE / f'{tid}.out.log'

        has_output = False
        output_size = 0
        if log_file.exists():
            output_size = max(output_size, log_file.stat().st_size)
        if out_file.exists():
            output_size = max(output_size, out_file.stat().st_size)

        # 检查产物文件 (任务应该产出的 .md / .json)
        product_files = list(BASE.glob(f'{tid}_*.md')) + list(BASE.glob(f'{tid}_*.json'))
        for pf in product_files:
            output_size += pf.stat().st_size

        if output_size < 100:  # < 100字节 = 空跑
            issues.append(f'{tid} ({t["name"]}) 空跑: 总产出 {output_size} 字节')

    return issues

def restart_scheduler():
    """重启调度器"""
    try:
        subprocess.Popen(
            ['python', '-u', str(BASE / 'task_scheduler_v2.py')],
            stdout=open(BASE / 'sched-v2-out.log', 'a', encoding='utf-8-sig'),
            stderr=open(BASE / 'sched-v2-err.log', 'a', encoding='utf-8-sig'),
        )
        log('调度器已重启')
        alert('调度器挂掉后已自动重启')
    except Exception as e:
        log(f'重启失败: {e}')
        alert(f'调度器重启失败: {e}')

def main():
    log('=== 调度器守护 v2 启动 (含产出验证) ===')
    last_output_check = 0

    while True:
        # 检查进程
        alive, pids = is_scheduler_alive()
        if not alive:
            log('!! 调度器挂了, 重启 !!')
            alert('夜间任务调度器挂掉, 正在重启')
            restart_scheduler()
        else:
            # 5 分钟只打一次
            if int(time.time()) % 300 < 120:
                log(f'OK 调度器 PID={pids[0] if pids else "?"} 健康')

        # 每 10 分钟检查任务产出
        if time.time() - last_output_check > 600:
            issues = check_task_outputs()
            if issues:
                msg = '任务空跑告警: ' + '; '.join(issues[:5])
                alert(msg)
            else:
                log('所有任务产出正常')
            last_output_check = time.time()

        time.sleep(120)

if __name__ == '__main__':
    main()
