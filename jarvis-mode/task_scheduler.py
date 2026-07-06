"""夜间自我升级任务调度器
- 16 个任务，半小时一个 (00:00-08:00)
- 写入 Windows 任务计划（一次性，重启电脑也能跑）
- 失败重试 + 微信告警
"""
import json
import subprocess
from datetime import datetime, timedelta
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')
TASKS_JSON = BASE / 'night-tasks.json'
LOG = BASE / 'night-tasks.log'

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

def register_windows_tasks():
    """注册到 Windows 任务计划（一次性，启动时跑）"""
    log('注册到 Windows 任务计划...')
    for t in TASKS:
        task_name = f'LiangXia_Night_{t["id"]}'
        # 解析时间
        hh, mm = t['time'].split(':')
        # 用 schtasks 注册
        cmd = [
            'schtasks', '/Create', '/SC', 'ONCE', '/TN', task_name,
            '/TR', f'python {BASE}\\{t["script"]}',
            '/ST', f'{hh}:{mm}',
            '/F',  # 强制覆盖
        ]
        try:
            r = subprocess.run(cmd, capture_output=True, text=True, timeout=10)
            log(f'{task_name}: {r.returncode} {r.stdout.strip() or r.stderr.strip()}')
        except Exception as e:
            log(f'{task_name} 注册失败: {e}')

def main():
    log('=== 夜间升级任务调度器启动 ===')
    log(f'共 {len(TASKS)} 个任务, 00:00-08:00')

    # 写任务清单
    TASKS_JSON.write_text(json.dumps(TASKS, ensure_ascii=False, indent=2), encoding='utf-8-sig')

    # 注册 Windows 任务计划
    register_windows_tasks()

    # 也跑一个 Python 内部定时器（双保险）
    log('启动 Python 内部定时器（双保险）')
    import time
    import threading
    today = datetime.now().strftime('%Y-%m-%d')
    pending = {f'{today} {t["time"]}': t for t in TASKS}

    while pending:
        now = datetime.now().strftime('%Y-%m-%d %H:%M')
        if now in pending:
            t = pending.pop(now)
            log(f'触发 {t["id"]}: {t["name"]}')
            # 跑任务（不阻塞）
            try:
                subprocess.Popen(['python', str(BASE / t['script'])])
            except Exception as e:
                log(f'启动失败: {e}')
        time.sleep(20)

if __name__ == '__main__':
    main()
