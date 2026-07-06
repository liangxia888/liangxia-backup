# -*- coding: utf-8 -*-
"""尝试打开 clawd.org.cn/forum + 截屏"""
import subprocess
import time
import sys
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

URL = 'https://clawd.org.cn/forum/'
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"

print('=' * 50)
print('1. 启动 Edge 打开 URL')
subprocess.Popen([EDGE, URL], creationflags=0x00000008)  # NEW_PROCESS
time.sleep(8)

print('2. 截屏')
import mss
from PIL import Image
from datetime import datetime
from pathlib import Path

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

with mss.mss() as sct:
    img = Image.frombytes('RGB', (1920, 1080), sct.grab(sct.monitors[1]).rgb)
    out = OUT / ('clawd-forum-%s.jpg' % ts)
    img.save(str(out), 'JPEG', quality=70)
    print('截图: %s %d KB' % (out, out.stat().st_size / 1024))

print('3. 检查 Edge 窗口')
import pygetwindow as gw
edges = [w for w in gw.getAllWindows() if w.title and 'Edge' in w.title]
for e in edges[:5]:
    print('  Edge: %s | (%d, %d) %dx%d' % (e.title[:60].encode('gbk', errors='replace').decode('gbk'), e.left, e.top, e.width, e.height))

print('4. 等 5 秒再截图 (页面加载)')
time.sleep(5)
with mss.mss() as sct:
    img = Image.frombytes('RGB', (1920, 1080), sct.grab(sct.monitors[1]).rgb)
    out2 = OUT / ('clawd-forum-loaded-%s.jpg' % ts)
    img.save(str(out2), 'JPEG', quality=70)
    print('截图2: %s %d KB' % (out2, out2.stat().st_size / 1024))

print('=' * 50)
print('完成')
