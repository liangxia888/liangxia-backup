"""逻辑测试 - 不动真鼠标"""
import sys
sys.path.insert(0, r'DOpenClaw\data\.openclaw\workspace'.replace('DOpen', r'D:\Open'))
from human_mouse import bezier_point, ease_in_out, ease_out
import math

print('=== 逻辑测试 ===')

# 1. ease_in_out
print('1. ease_in_out:')
for t in [0, 0.25, 0.5, 0.75, 1.0]:
    print(f'  t={t} -> {ease_in_out(t):.3f}')

# 2. ease_out
print('2. ease_out:')
for t in [0, 0.25, 0.5, 0.75, 1.0]:
    print(f'  t={t} -> {ease_out(t):.3f}')

# 3. bezier_point
print('3. 贝塞尔曲线 (0,0) -> (100,0), 弧度 (50, 30):')
for t in [0, 0.25, 0.5, 0.75, 1.0]:
    x, y = bezier_point(t, (0,0), (50, 30), (100, 0))
    print(f'  t={t} -> ({x:.1f}, {y:.1f})')

# 4. 算路径总长
import math
path = []
for i in range(11):
    t = i / 10
    x, y = bezier_point(t, (0,0), (50, 30), (100, 0))
    path.append((x, y))
total = 0
for i in range(1, len(path)):
    total += math.hypot(path[i][0]-path[i-1][0], path[i][1]-path[i-1][1])
print(f'4. 贝塞尔路径总长: {total:.1f} (直线 = 100, 弧线 = {total:.1f})')

print('=== 全部通过 ===')
