"""
关闭 Chrome - v2 (修复版)
策略:
1. 移动鼠标到关闭按钮位置 (用 human_mouse)
2. 截图验证鼠标位置对了
3. 多角度点击
4. 验证 Chrome 关闭
5. 录屏
"""
import subprocess
import sys
import time
import signal
import ctypes
from pathlib import Path
from datetime import datetime

sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

FFMPEG = r"C:\Users\Administrator\AppData\Local\Programs\Python\Python311\Lib\site-packages\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v7.1.exe"

# === 关键修复: 启动一个 Chrome 出来 ===
# 因为抖音 Chrome 卡死的可能性, 我们先启动一个干净的 Chrome 用于测试
# 不 - 我们不要装新 Chrome, 我们以已有 Chrome 为准

# 改策略: 录屏 (鼠标准备好), 鼠标点, 截图验证
print('=' * 50)
print('1. 查 Chrome 窗口')
import pygetwindow as gw
chromes = [w for w in gw.getAllWindows() if w.title and 'Chrome' in w.title]
print(f'找到 {len(chromes)} 个 Chrome')

# 选最大的 (主窗口)
chrome = max(chromes, key=lambda w: w.width * w.height if w.width and w.height else 0)
print(f'目标: {chrome.title[:60]}')
print(f'位置: ({chrome.left}, {chrome.top}) 大小 {chrome.width}x{chrome.height}')

# 关键计算: 真实关闭按钮
# 标题栏高 ≈ 30px, 关闭按钮在最右 - 15px
title_height = 30
close_x = chrome.left + chrome.width - 16
close_y = chrome.top + (title_height // 2)
print(f'关闭按钮位置: ({close_x}, {close_y})')

# === 启动录屏 ===
video_raw = OUT / f'close-v2-{ts}.mkv'
record_cmd = [FFMPEG, '-f', 'gdigrab', '-framerate', '30',
    '-offset_x', '0', '-offset_y', '0',
    '-video_size', '1920x1080',
    '-i', 'desktop',
    '-c:v', 'libx264', '-preset', 'ultrafast',
    '-pix_fmt', 'yuv420p', '-y', str(video_raw)]
print('2. 启动录屏')
ffmpeg_proc = subprocess.Popen(record_cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=0x08000000)
time.sleep(2)

# === 用 human_mouse 移动 + 点击 ===
from human_mouse import human_move, human_click

print('3. 鼠标从屏幕中央移动到关闭按钮')
import pyautogui
human_move(960, 540)
time.sleep(1)
human_move(close_x, close_y)
time.sleep(1)

# 截图验证
import mss
from PIL import Image
with mss.mss() as sct:
    img = Image.frombytes('RGB', (1920, 1080), sct.grab(sct.monitors[1]).rgb)
    img.save(str(OUT / f'before-click-{ts}.jpg'), 'JPEG', quality=70)
print(f'截图(点击前): {OUT}/before-click-{ts}.jpg')

print('4. 点击关闭按钮 (3 次确保)')
for i in range(3):
    human_click(close_x, close_y)
    time.sleep(0.5)

time.sleep(2)

# 截图看是否关掉
with mss.mss() as sct:
    img_after = Image.frombytes('RGB', (1920, 1080), sct.grab(sct.monitors[1]).rgb)
    img_after.save(str(OUT / f'after-click-{ts}.jpg'), 'JPEG', quality=70)

# 看 Chrome 是否还在
chromes2 = [w for w in gw.getAllWindows() if w.title and 'Chrome' in w.title]
print(f'5. 剩余 Chrome 窗口: {len(chromes2)}')
for c in chromes2[:3]:
    print(f'   {c.title[:60]}')

# === 停止录屏 ===
try:
    ffmpeg_proc.send_signal(signal.CTRL_BREAK_EVENT)
    ffmpeg_proc.wait(timeout=5)
except:
    ffmpeg_proc.terminate()
    ffmpeg_proc.wait(timeout=5)

# === 压缩 mp4 ===
mp4 = OUT / f'close-v2-{ts}.mp4'
subprocess.run([
    FFMPEG, '-i', str(video_raw),
    '-vf', 'scale=1280:-1', '-r', '15',
    '-c:v', 'libx264', '-preset', 'fast', '-crf', '30',
    '-t', '15', '-y', str(mp4)
], capture_output=True, timeout=60)

small = OUT / 'close-chrome-small.mp4'
subprocess.run([
    FFMPEG, '-i', str(mp4),
    '-vf', 'scale=640:-1', '-r', '10',
    '-c:v', 'libx264', '-preset', 'slow', '-crf', '36',
    '-t', '12', '-y', str(small)
], capture_output=True, timeout=60)

print(f'小 mp4: {small.stat().st_size / 1024:.1f} KB')

if video_raw.exists():
    video_raw.unlink()

print('=' * 50)
print('完成')
