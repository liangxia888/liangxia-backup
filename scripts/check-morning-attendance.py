# -*- coding: utf-8 -*-
import sys
import datetime
sys.stdout.reconfigure(encoding='utf-8')

# Current time check
now = datetime.datetime.now()
print(f'=== 早班技师打卡检查 ===')
print(f'当前时间: {now.strftime("%Y-%m-%d %H:%M:%S")}')
print()

# Check if it's time for the 12:30 check
if now.hour < 12 or (now.hour == 12 and now.minute < 25):
    print('[!] 还未到检查时间 (12:25-12:35)')
    print('建议: 等待到12:25后再执行检查')
elif now.hour > 12 or (now.hour == 12 and now.minute > 35):
    print('[!] 已过检查时间 (12:25-12:35)')
    print('建议: 执行补检查')
else:
    print('[OK] 正在检查时间窗口内 (12:25-12:35)')
    print('建议: 立即执行检查')

print()
print('=== 检查项目 ===')
print('1. 检查早班技师是否已打卡上班')
print('2. 检查是否有迟到打卡 (12:30后)')
print('3. 对比排班表确认漏打卡情况')
print()
print('=== 数据需求 ===')
print('需要从掌门银系统获取以下数据:')
print('1. 技师排钟量记录 - 筛选"员工上班"类型')
print('2. 时间范围: 2026-06-14 08:00:00 至 2026-06-14 12:30:00')
print('3. 对比排班表确认应到人数')
