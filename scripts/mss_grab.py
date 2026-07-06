import mss
from PIL import Image
from datetime import datetime

print(f'Current time: {datetime.now().strftime("%H:%M:%S")}')

with mss.mss() as sct:
    print(f'Monitors: {sct.monitors}')
    # 抓主屏 (monitors[1] = primary)
    img = sct.grab(sct.monitors[1])
    print(f'Grabbed: {img.size}')
    # 存 png
    Image.frombytes('RGB', img.size, img.bgra, 'raw', 'BGRX').save(r'D:\OpenClaw\data\.openclaw\workspace\screenshots\mss.png')
    # 存jpg
    Image.frombytes('RGB', img.size, img.bgra, 'raw', 'BGRX').save(r'D:\OpenClaw\data\.openclaw\workspace\screenshots\mss.jpg', quality=85)
print('Saved mss.png and mss.jpg')
