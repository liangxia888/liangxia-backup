# -*- coding: utf-8 -*-
"""
关闭 Edge - v3 (干净版)
"""
import subprocess
import sys
import time
import signal
import io
from pathlib import Path
from datetime import datetime

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8', errors='replace')
sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

FFMPEG = r"C:\Users\Administrator\AppData\Local\Programs\Python\Python311\Lib\site-packages\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v7.1.exe"

print('1. 查 Edge 窗口')
import pygetwindow as gw
edges = [w for w in gw.getAllWindows() if w.title and 'Edge' in w.title]
print(f'找到 {len(edges)} 个 Edge')

if not edges:
    print('没有 Edge 窗口, 重启')
    subprocess.Popen([r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe", "https://www.baidu.com"])
    time.sleep(5)
    edges = [w for w in gw.getAllWindows() if w.title and 'Edge' in w.title]
    print(f'重启后找到 {len(edges)}')

edge = max(edges, key=lambda w: w.width * w.height if w.width and w.height else 0)
print(('目标: ' + edge.title[:60]).encode('gbk', errors='replace').decode('gbk'))
print(f'位置: ({edge.left}, {edge.top}) 大小 {edge.width}x{edge.height}')

close_x = edge.left + edge.width - 16
close_y = edge.top + 15
print(f'关闭按钮: ({close_x}, {close_y})')

# 启动录屏
video_raw = OUT / ('close-v3-%s.mkv' % ts)
record_cmd = [FFMPEG, '-f', 'gdigrab', '-framerate', '30',
    '-offset_x', '0', '-offset_y', '0', '-video_size', '1920x1080',
    '-i', 'desktop', '-c:v', 'libx264', '-preset', 'ultrafast',
    '-pix_fmt', 'yuv420p', '-y', str(video_raw)]
print('2. 启动录屏')
ffmpeg_proc = subprocess.Popen(record_cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=0x08000000)
time.sleep(2)

from human_mouse import human_move, human_click

print('3. 鼠标从中央移动到关闭按钮')
import pyautogui
human_move(960, 540)
time.sleep(1)
human_move(close_x, close_y)
time.sleep(1)

# 截图前
import mss
from PIL import Image
with mss.mss() as sct:
    img = Image.frombytes('RGB', (1920, 1080), sct.grab(sct.monitors[1]).rgb)
    img.save(str(OUT / ('before-%s.jpg' % ts)), 'JPEG', quality=70)
print('截图(点击前) 保存')

print('4. 点击 3 次')
for i in range(3):
    human_click(close_x, close_y)
    time.sleep(0.5)

time.sleep(2)

# 截图后
with mss.mss() as sct:
    img2 = Image.frombytes('RGB', (1920, 1080), sct.grab(sct.monitors[1]).rgb)
    img2.save(str(OUT / ('after-%s.jpg' % ts)), 'JPEG', quality=70)

edges2 = [w for w in gw.getAllWindows() if w.title and 'Edge' in w.title]
print(f'5. 剩余 Edge 窗口: {len(edges2)}')

try:
    ffmpeg_proc.send_signal(signal.CTRL_BREAK_EVENT)
    ffmpeg_proc.wait(timeout=5)
except:
    ffmpeg_proc.terminate()
    ffmpeg_proc.wait(timeout=5)

mp4 = OUT / ('close-v3-%s.mp4' % ts)
subprocess.run([FFMPEG, '-i', str(video_raw),
    '-vf', 'scale=1280:-1', '-r', '15',
    '-c:v', 'libx264', '-preset', 'fast', '-crf', '30',
    '-t', '15', '-y', str(mp4)], capture_output=True, timeout=60)

small = OUT / 'close-edge-small.mp4'
subprocess.run([FFMPEG, '-i', str(mp4),
    '-vf', 'scale=640:-1', '-r', '10',
    '-c:v', 'libx264', '-preset', 'slow', '-crf', '36',
    '-t', '12', '-y', str(small)], capture_output=True, timeout=60)

print('小 mp4: %.1f KB' % (small.stat().st_size / 1024))

if video_raw.exists():
    video_raw.unlink()

print('完成')
