"""查屏幕布局 + 鼠标位置"""
import mss
import pyautogui

with mss.mss() as sct:
    for i, m in enumerate(sct.monitors):
        left = m['left']
        top = m['top']
        w = m['width']
        h = m['height']
        print(f'Screen {i}: left={left}, top={top}, w={w}x{h}')

print(f'Mouse now: {pyautogui.position()}')
