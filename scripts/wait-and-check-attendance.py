# -*- coding: utf-8 -*-
import sys
import time
import datetime
sys.stdout.reconfigure(encoding='utf-8')

# Wait until 12:25
target_time = datetime.datetime.now().replace(hour=12, minute=25, second=0, microsecond=0)
now = datetime.datetime.now()

if now < target_time:
    wait_seconds = (target_time - now).total_seconds()
    print(f'等待 {wait_seconds:.0f} 秒直到 12:25...')
    time.sleep(wait_seconds)

print('=== 开始早班技师打卡检查 ===')
print(f'检查时间: {datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")}')
print()
print('请执行以下步骤:')
print('1. 从掌门银系统获取技师排钟量记录')
print('2. 筛选"员工上班"类型')
print('3. 时间范围: 2026-06-14 08:00:00 至 2026-06-14 12:30:00')
print('4. 分析是否有技师未打卡或迟到')
print()
print('执行命令:')
print('python D:\\OpenClaw\\data\\.openclaw\\workspace\\scripts\\analyze-attendance.py')
