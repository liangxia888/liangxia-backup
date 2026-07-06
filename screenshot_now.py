"""截屏 v2"""
import mss
from PIL import Image
from pathlib import Path
from datetime import datetime

OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
OUT.mkdir(exist_ok=True)
ts = datetime.now().strftime('%Y%m%d-%H%M%S')

with mss.mss() as sct:
    monitor = sct.monitors[1]
    img = sct.grab(monitor)
    # 用 .rgb (新 mss API)
    full_path = OUT / f'screen-{ts}.png'
    pil_img = Image.frombytes('RGB', (img.width, img.height), img.rgb)
    pil_img.save(str(full_path))
    print(f'截屏: {full_path} {pil_img.size}')

# 缩图 1600x900 q=10
pil_img.thumbnail((1600, 900))
jpg_path = OUT / f'screen-{ts}.jpg'
pil_img.save(str(jpg_path), 'JPEG', quality=10)
print(f'缩图: {jpg_path} {jpg_path.stat().st_size} bytes')
