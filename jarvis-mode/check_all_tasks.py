"""汇总夜间16任务结果"""
import json
from pathlib import Path
from datetime import datetime

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\jarvis-mode')

TASKS = [
    ('T1', '00:00', '跨会话记忆自检'),
    ('T2', '00:30', '老板偏好深度学习'),
    ('T3', '01:00', '失败教训复盘'),
    ('T4', '01:30', 'HEARTBEAT优化'),
    ('T5', '02:00', 'clawhub技能扫描'),
    ('T6', '02:30', '失联告警脚本'),
    ('T7', '03:00', '整点保命器'),
    ('T8', '03:30', '桥接+v2.2升级'),
    ('T9', '04:00', '92模型连通性测试'),
    ('T10', '04:30', '5个新Agent'),
    ('T11', '05:00', '微信风控指南'),
    ('T12', '05:30', '视觉模型对比'),
    ('T13', '06:00', 'AI群压力测试'),
    ('T14', '06:30', '24个整点模板'),
    ('T15', '07:00', '备份+清理'),
    ('T16', '07:30', '战前汇报'),
]

print('=' * 60)
print(f'夜间升级 16 任务汇总 ({datetime.now().strftime("%Y-%m-%d %H:%M")})')
print('=' * 60)

for tid, time, name in TASKS:
    log_file = BASE / f'{tid}.log'
    out_file = BASE / f'{tid}.out.log'
    if log_file.exists():
        lines = log_file.read_text(encoding='utf-8-sig').strip().split('\n')
        last_line = lines[-1] if lines else 'no log'
        size = log_file.stat().st_size
        status = 'OK' if size > 50 else 'EMPTY'
    elif out_file.exists():
        size = out_file.stat().st_size
        status = 'OK(out)' if size > 50 else 'EMPTY'
    else:
        status = 'MISSING'
    print(f'  {time} [{tid}] {status:8s} | {name}')

# 检查产出文件
print('\n' + '=' * 60)
print('产出文件:')
print('=' * 60)
for f in BASE.glob('*.md'):
    print(f'  {f.name}  ({f.stat().st_size} bytes)')
for f in BASE.glob('*.json'):
    print(f'  {f.name}  ({f.stat().st_size} bytes)')
