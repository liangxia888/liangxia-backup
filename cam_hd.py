"""开摄像头 + 截屏 (高清版)"""
import cv2
import time
from pathlib import Path
from datetime import datetime

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

cap = cv2.VideoCapture(0)
# 设高清
cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)
cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)

if not cap.isOpened():
    print('摄像头打不开')
    exit(1)

# 预热 2 秒
for _ in range(10):
    cap.read()
    time.sleep(0.1)
ret, frame = cap.read()
if not ret:
    print('读不到画面')
    cap.release()
    exit(1)

frame = cv2.flip(frame, 1)
h, w = frame.shape[:2]
print(f'原始尺寸: {w}x{h}')

# 加时间水印
from PIL import Image, ImageDraw, ImageFont
import numpy as np
img = Image.fromarray(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))
draw = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype("arial.ttf", 36)
except: font = ImageFont.load_default()
ts_str = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
draw.rectangle([(20, 20), (520, 70)], fill=(0,0,0))
draw.text((30, 30), f'CAM {ts_str}', fill=(0,255,0), font=font)
img = cv2.cvtColor(np.array(img), cv2.COLOR_RGB2BGR)

raw = OUT / f'cam-hd-{ts}.png'
cv2.imwrite(str(raw), img)

pil = Image.open(str(raw))
pil.thumbnail((1600, 900))
jpg = OUT / f'cam-hd-{ts}.jpg'
pil.save(str(jpg), 'JPEG', quality=10)
print(f'高清缩图: {jpg} {jpg.stat().st_size} bytes')

cap.release()
