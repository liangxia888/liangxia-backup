"""
测 human_mouse + 录屏
- 同时跑 录屏 + 鼠标移动
- 最后导出视频
"""
import subprocess
import sys
import time
import os
import signal
from pathlib import Path
from datetime import datetime

sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

FFMPEG = r"C:\Users\Administrator\AppData\Local\Programs\Python\Python311\Lib\site-packages\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v7.1.exe"
video_raw = OUT / f'mouse-record-{ts}.mkv'
print(f'录屏文件: {video_raw}')

# 启 ffmpeg gdigrab 录屏 (后台)
# gdigrab 需要指定窗口或区域, 我们用 desktop 模式
record_cmd = [
    FFMPEG,
    '-f', 'gdigrab',
    '-framerate', '30',
    '-offset_x', '0',
    '-offset_y', '0',
    '-video_size', '1920x1080',
    '-i', 'desktop',
    '-c:v', 'libx264',
    '-preset', 'ultrafast',
    '-pix_fmt', 'yuv420p',
    '-y',
    str(video_raw)
]
print('启动 ffmpeg 录屏...')
ffmpeg_proc = subprocess.Popen(
    record_cmd,
    stdout=subprocess.DEVNULL,
    stderr=subprocess.DEVNULL,
    creationflags=0x08000000  # CREATE_NO_WINDOW
)
time.sleep(2)  # 等 ffmpeg 起来

print('ffmpeg 录屏中... 现在开始移动鼠标')

# 跑 human_mouse 测试
from human_mouse import human_move, human_click, human_drag

# 1. Z 字形
print('1. Z 字形移动')
human_move(300, 300)
time.sleep(0.5)
human_move(1500, 300)
time.sleep(0.5)
human_move(300, 700)
time.sleep(0.5)
human_move(1500, 700)
time.sleep(0.5)

# 2. 画圆弧
print('2. 画弧形')
for angle in range(0, 360, 30):
    import math
    cx, cy = 960, 540
    r = 200
    x = cx + r * math.cos(math.radians(angle))
    y = cy + r * math.sin(math.radians(angle))
    human_move(int(x), int(y))
    time.sleep(0.1)

# 3. 点击中心
print('3. 点击中心')
human_click(960, 540)
time.sleep(0.5)

# 4. 拖拽
print('4. 拖拽')
human_drag(400, 400, 1200, 700)
time.sleep(0.5)

# 5. 回到中心
print('5. 回到中心')
human_move(960, 540)
time.sleep(1)

print('停止录屏...')
# 停止 ffmpeg
try:
    ffmpeg_proc.send_signal(signal.CTRL_BREAK_EVENT)
    ffmpeg_proc.wait(timeout=5)
except:
    ffmpeg_proc.terminate()
    ffmpeg_proc.wait(timeout=5)

print(f'录屏结束: {video_raw}')
print(f'大小: {video_raw.stat().st_size / 1024 / 1024:.1f} MB')

# 转 mp4 小尺寸
mp4 = OUT / f'mouse-record-{ts}.mp4'
print('压缩 mp4...')
subprocess.run([
    FFMPEG,
    '-i', str(video_raw),
    '-vf', 'scale=1280:-1',
    '-c:v', 'libx264',
    '-preset', 'fast',
    '-crf', '28',
    '-y',
    str(mp4)
], capture_output=True, timeout=120)

print(f'mp4: {mp4} {mp4.stat().st_size / 1024 / 1024:.1f} MB')

# 删除原始 mkv 节省空间
if video_raw.exists():
    video_raw.unlink()

print('=== 完成 ===')