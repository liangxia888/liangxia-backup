"""测试 human_mouse"""
import sys
sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')
from human_mouse import human_move, human_click, human_drag, human_type
import pyautogui
import time

print('=== human_mouse 测试 ===')
w, h = pyautogui.size()
print(f'屏幕: {w}x{h}')

# 测试 1: 画一个 Z 字形移动 (贝塞尔曲线看得见)
print('1. Z 字形贝塞尔移动 (从左上到右下)')
human_move(200, 200)
time.sleep(0.3)
human_move(800, 200)  # 横向
time.sleep(0.3)
human_move(200, 600)  # 斜下
time.sleep(0.3)
human_move(800, 600)  # 横向
print('OK')

# 测试 2: 点击中心
print('2. 点击屏幕中心')
human_click(w//2, h//2)
print('OK')

# 测试 3: 拖拽
print('3. 拖拽')
human_drag(300, 300, 700, 500)
print('OK')

print('=== 完成 ===')
