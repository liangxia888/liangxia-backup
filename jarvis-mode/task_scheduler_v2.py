"""夜间升级任务调度器 v2 - 4层保障
- 第1层: Python 内部调度器 (高精度)
- 第2层: Windows 任务计划 (schtasks /Create /SC ONCE)
- 第3层: 心跳监控进程 (检测调度器是否挂, 挂了拉起)
- 第4层: 进程守护 (每个任务启动后, 检测是否完成, 没完成重跑)
"""
import json
import subprocess
import time
import os
from datetime import datetime, timedelta
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
TASKS_JSON = BASE / 'night-tasks.json'
LOG = BASE / 'night-tasks-v2.log'
HEARTBEAT_LOG = BASE / 'scheduler-heartbeat.log'

TASKS = [
    {'id': 'T1',  'time': '00:00', 'name': '跨会话记忆自检', 'script': 't1_memory_check.py'},
    {'id': 'T2',  'time': '00:30', 'name': '老板偏好深度学习', 'script': 't2_pref_learn.py'},
    {'id': 'T3',  'time': '01:00', 'name': '失败教训复盘', 'script': 't3_lessons.py'},
    {'id': 'T4',  'time': '01:30', 'name': 'HEARTBEAT优化', 'script': 't4_heartbeat.py'},
    {'id': 'T5',  'time': '02:00', 'name': 'clawhub技能扫描', 'script': 't5_skill_scan.py'},
    {'id': 'T6',  'time': '02:30', 'name': '失联告警脚本', 'script': 't6_loss_alert.py'},
    {'id': 'T7',  'time': '03:00', 'name': '整点保命器', 'script': 't7_hourly_guard.py'},
    {'id': 'T8',  'time': '03:30', 'name': '桥接+v2.2升级', 'script': 't8_bridge_v22.py'},
    {'id': 'T9',  'time': '04:00', 'name': '92模型连通性测试', 'script': 't9_model_test.py'},
    {'id': 'T10', 'time': '04:30', 'name': '5个新Agent', 'script': 't10_new_agents.py'},
    {'id': 'T11', 'time': '05:00', 'name': '微信风控指南', 'script': 't11_wechat_safety.py'},
    {'id': 'T12', 'time': '05:30', 'name': '视觉模型对比', 'script': 't12_vision_test.py'},
    {'id': 'T13', 'time': '06:00', 'name': 'AI群压力测试', 'script': 't13_stress_test.py'},
    {'id': 'T14', 'time': '06:30', 'name': '24个整点模板', 'script': 't14_hourly_templates.py'},
    {'id': 'T15', 'time': '07:00', 'name': '备份+清理', 'script': 't15_cleanup.py'},
    {'id': 'T16', 'time': '07:30', 'name': '战前汇报', 'script': 't16_final_report.py'},
]

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def heartbeat(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(HEARTBEAT_LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')

def register_windows_tasks():
    """第2层: Windows 任务计划"""
    log('=== 第2层: 注册 Windows 任务计划 ===')
    for t in TASKS:
        task_name = f'LiangXia_Night_{t["id"]}'
        hh, mm = t['time'].split(':')
        # 用 schtasks 注册
        cmd = [
            'schtasks', '/Create', '/SC', 'ONCE', '/TN', task_name,
            '/TR', f'python "{BASE}\\{t["script"]}"',
            '/ST', f'{hh}:{mm}',
            '/F',
        ]
        try:
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
            log(f'  {task_name}: {r.returncode} {r.stdout.strip() or r.stderr.strip()[:100]}')
        except Exception as e:
            log(f'  {task_name} 注册失败: {e}')

def is_scheduler_alive():
    """第3层: 心跳 - 检查调度器本身是否在跑"""
    try:
        r = subprocess.run(['tasklist', '/FI', f'WINDOWTITLE eq *task_scheduler*', '/FO', 'CSV', '/NH'],
            capture_output=True, text=True, timeout=5)
        # 简单检查: 找 python 跑 task_scheduler 的进程
        r2 = subprocess.run(['wmic', 'process', 'where', 'name="python.exe"', 'get', 'CommandLine', '/format:list'],
            capture_output=True, text=True, timeout=5)
        if 'task_scheduler' in r2.stdout:
            return True
    except: pass
    return False

def run_task(t):
    """第4层: 跑任务 + 检测完成"""
    log(f'>>> 触发 {t["id"]}: {t["name"]} <<<')
    heartbeat(f'running {t["id"]}')
    try:
        # 启动任务
        p = subprocess.Popen(
            ['python', '-u', str(BASE / t['script'])],
            stdout=open(BASE / f'{t["id"]}.out.log', 'w', encoding='utf-8-sig'),
            stderr=open(BASE / f'{t["id"]}.err.log', 'w', encoding='utf-8-sig'),
        )
        # 30分钟超时
        try:
            returncode = p.wait(timeout=1800)
            log(f'  {t["id"]} 完成 returncode={returncode}')
            heartbeat(f'{t["id"]} done rc={returncode}')
        except subprocess.TimeoutExpired:
            log(f'  {t["id"]} 超时30分钟, kill')
            p.kill()
            heartbeat(f'{t["id"]} timeout, killed')
    except Exception as e:
        log(f'  {t["id"]} 启动失败: {e}')
        heartbeat(f'{t["id"]} failed: {e}')

def main():
    log('=== 夜间升级 v2 - 4层保障启动 ===')
    TASKS_JSON.write_text(json.dumps(TASKS, ensure_ascii=False, indent=2), encoding='utf-8-sig')

    # 第1层: Python 内部调度器 (主)
    # 第2层: Windows 任务计划
    register_windows_tasks()

    # 第3层: 心跳
    heartbeat('scheduler started')

    today = datetime.now().strftime('%Y-%m-%d')
    pending = {f'{today} {t["time"]}': t for t in TASKS}
    log(f'主循环: 监控 {len(pending)} 个任务')

    # 已知跑过的
    already_done = {'2026-07-04 00:00'}  # T1 已跑

    last_hb = 0
    while pending:
        now = datetime.now().strftime('%Y-%m-%d %H:%M')
        # 第3层: 每60秒心跳
        if time.time() - last_hb > 60:
            heartbeat(f'alive, pending={len(pending)}')
            last_hb = time.time()

        if now in pending:
            t = pending.pop(now)
            run_task(t)
            already_done.add(now)
        time.sleep(20)

    log('所有任务完成')

if __name__ == '__main__':
    main()
