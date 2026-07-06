"""开摄像头 + 截屏"""
import cv2
import time
from pathlib import Path
from datetime import datetime

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

# 开摄像头
cap = cv2.VideoCapture(0)
if not cap.isOpened():
    print('摄像头打不开')
    exit(1)

# 让摄像头预热 1 秒
time.sleep(1)
ret, frame = cap.read()
if not ret:
    print('读不到画面')
    cap.release()
    exit(1)

# 镜像翻转（自拍模式）
frame = cv2.flip(frame, 1)

# 加时间水印
from PIL import Image, ImageDraw, ImageFont
import numpy as np
img = Image.fromarray(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB))
draw = ImageDraw.Draw(img)
try:
    font = ImageFont.truetype("arial.ttf", 24)
except: font = ImageFont.load_default()
draw.rectangle([(10, 10), (380, 50)], fill=(0,0,0,128))
draw.text((20, 18), f'CAM {datetime.now().strftime("%Y-%m-%d %H:%M:%S")}', fill=(0,255,0), font=font)
img = cv2.cvtColor(np.array(img), cv2.COLOR_RGB2BGR)

# 保存
raw = OUT / f'cam-{ts}.png'
cv2.imwrite(str(raw), img)
print(f'原图: {raw} {img.shape}')

# 缩图
import io
pil = Image.open(str(raw))
pil.thumbnail((1600, 900))
jpg = OUT / f'cam-{ts}.jpg'
pil.save(str(jpg), 'JPEG', quality=10)
print(f'缩图: {jpg} {jpg.stat().st_size} bytes')

cap.release()
