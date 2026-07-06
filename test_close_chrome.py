"""
用 human_mouse 像真人一样点 Chrome 关闭按钮 + 录屏
"""
import subprocess
import sys
import time
import signal
from pathlib import Path
from datetime import datetime

sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

FFMPEG = r"C:\Users\Administrator\AppData\Local\Programs\Python\Python311\Lib\site-packages\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v7.1.exe"
video_raw = OUT / f'close-chrome-{ts}.mkv'

# 启 ffmpeg 录屏
record_cmd = [
    FFMPEG, '-f', 'gdigrab', '-framerate', '30',
    '-offset_x', '0', '-offset_y', '0',
    '-video_size', '1920x1080',
    '-i', 'desktop',
    '-c:v', 'libx264', '-preset', 'ultrafast',
    '-pix_fmt', 'yuv420p', '-y', str(video_raw)
]
print('启动录屏...')
ffmpeg_proc = subprocess.Popen(record_cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=0x08000000)
time.sleep(2)

# 找 Chrome 窗口
import pygetwindow as gw
print('查 Chrome 窗口...')
chromes = []
for w in gw.getAllWindows():
    if 'Chrome' in w.title or 'Chrome' in str(w):
        chromes.append(w)
        print(f'  Chrome: {w.title} | 位置 ({w.left}, {w.top}) | 大小 {w.width}x{w.height}')

if not chromes:
    print('❌ 没找到 Chrome, 中止')
    ffmpeg_proc.terminate()
    exit(1)

chrome = chromes[0]
# 计算关闭按钮位置
# 关闭按钮在右上角，约 (left+width-20, top+15)
close_x = chrome.left + chrome.width - 20
close_y = chrome.top + 15
print(f'关闭按钮位置: ({close_x}, {close_y})')

# 用 human_mouse
from human_mouse import human_move, human_click

# 1. 鼠标移到桌面上空 (从 (0,0) 移到 Chrome 附近)
print('1. 鼠标移到屏幕中点 (背景)')
human_move(960, 540)
time.sleep(1)

# 2. 像真人一样移到关闭按钮
print('2. 像真人一样移到关闭按钮')
human_move(close_x, close_y)
time.sleep(0.5)

# 3. 像真人一样点击 (不规则偏移)
print('3. 像真人一样点击关闭按钮')
human_click(close_x, close_y)

# 4. 等 Chrome 关闭
time.sleep(2)

# 5. 检查 Chrome 是否真的关了
remaining = []
for w in gw.getAllWindows():
    if 'Chrome' in w.title or 'Chrome' in str(w):
        remaining.append(w)
print(f'剩余 Chrome 窗口: {len(remaining)}')
if remaining:
    for r in remaining:
        print(f'  {r.title}')

# 停止录屏
try:
    ffmpeg_proc.send_signal(signal.CTRL_BREAK_EVENT)
    ffmpeg_proc.wait(timeout=5)
except:
    ffmpeg_proc.terminate()
    ffmpeg_proc.wait(timeout=5)

# 压缩 mp4
mp4 = OUT / f'close-chrome-{ts}.mp4'
subprocess.run([
    FFMPEG, '-i', str(video_raw),
    '-vf', 'scale=1280:-1', '-r', '15',
    '-c:v', 'libx264', '-preset', 'fast', '-crf', '30',
    '-t', '20', '-y', str(mp4)
], capture_output=True, timeout=120)

# 极限小压
small = OUT / 'close-chrome-small.mp4'
subprocess.run([
    FFMPEG, '-i', str(mp4),
    '-vf', 'scale=640:-1', '-r', '10',
    '-c:v', 'libx264', '-preset', 'slow', '-crf', '36',
    '-t', '15', '-y', str(small)
], capture_output=True, timeout=120)

print(f'原 mp4: {mp4.stat().st_size / 1024:.1f} KB')
print(f'小 mp4: {small.stat().st_size / 1024:.1f} KB')

# 清理
if video_raw.exists():
    video_raw.unlink()
if mp4.exists() and mp4.stat().st_size > 200_000:
    pass  # 留着
else:
    if mp4.exists(): mp4.unlink()

print('=== 完成 ===')