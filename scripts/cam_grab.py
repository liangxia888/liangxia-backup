import cv2
import sys
from datetime import datetime

# 试0号摄像头
cap = cv2.VideoCapture(0)
if not cap.isOpened():
    print('Camera 0 not opened, trying 1...')
    cap = cv2.VideoCapture(1)
if not cap.isOpened():
    print('No camera available')
    sys.exit(1)

# 设高分辨率
cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)

ret, frame = cap.read()
if not ret:
    print('Failed to read frame')
    cap.release()
    sys.exit(1)

# 镜像翻转（摄像头默认是镜像的，像镜子）
frame = cv2.flip(frame, 1)

# 加时间水印
h, w = frame.shape[:2]
ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
cv2.putText(frame, ts, (10, h-20), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)

path = r'D:\OpenClaw\data\.openclaw\workspace\screenshots\camera.jpg'
cv2.imwrite(path, frame, [cv2.IMWRITE_JPEG_QUALITY, 90])
print(f'Saved: {path}')
print(f'Resolution: {w}x{h}')
cap.release()
