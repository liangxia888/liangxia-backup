# -*- coding: utf-8 -*-
import sys
sys.stdout.reconfigure(encoding='utf-8')

# Analyze technician service data for time theft (偷钟偷时)
data = [
    ('97', '沐云·清风', '23:44:39', '23:47:56', '01:05:07', 78, 0, 78, '已下钟'),
    ('999', '专业采耳', '23:27:25', '00:05:28', '00:05:32', 1, 0, 1, '已下钟'),
    ('18', '沐云·清风', '23:25:44', '23:30:01', '00:23:42', 54, 0, 54, '已下钟'),
    ('86', '沐云·清风', '23:22:27', '23:25:49', '00:43:36', 78, 0, 78, '已下钟'),
    ('06', '沐云·康养', '23:14:04', '23:16:00', '00:45:59', 90, 0, 90, '已下钟'),
    ('07', '沐云·清风', '22:54:19', '22:54:38', '00:13:42', 80, 0, 80, '已下钟'),
    ('33', '沐云·轻奢', '22:49:12', '22:51:30', '00:19:10', 88, 0, 88, '已下钟'),
    ('02', '沐云·轻奢', '22:45:58', '22:56:55', '00:18:36', 82, 0, 82, '已下钟'),
]

print('=== 技师服务明细分析 (6月10日晚-6月11日凌晨) ===')
print()

anomalies = []
for d in data:
    tid, proj, dispatch, start, end, total, pause, service, status = d
    
    # Calculate dispatch to start delay
    dp = dispatch.split(':')
    sp = start.split(':')
    dm = int(dp[0]) * 60 + int(dp[1])
    sm = int(sp[0]) * 60 + int(sp[1])
    if sm < dm:
        sm += 24 * 60
    delay = sm - dm
    
    issues = []
    if delay > 5:
        issues.append(f'派钟到上钟延迟{delay}分钟')
    if total == 1:
        issues.append('用时仅1分钟(严重异常)')
    elif total < 60 and proj not in ('专业修脚', '洗耳', '专业采耳'):
        issues.append(f'总用时仅{total}分钟(偏短)')
    
    print(f'技师{tid} | {proj}')
    print(f'  派钟:{dispatch} -> 上钟:{start} -> 下钟:{end}')
    print(f'  总用时:{total}分 | 暂停:{pause}分 | 服务:{service}分')
    if issues:
        print(f'  [!] 问题: {" | ".join(issues)}')
        anomalies.append((tid, proj, issues))
    else:
        print(f'  [OK] 正常')
    print()

print('=== 总结 ===')
if anomalies:
    for tid, proj, issues in anomalies:
        print(f'[!] 技师{tid} {proj}: {", ".join(issues)}')
else:
    print('[OK] 未发现异常')
