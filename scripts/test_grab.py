from PIL import ImageGrab
import time
from datetime import datetime

print('=== Test all grab methods ===')
print(f'Current system time: {datetime.now().strftime("%H:%M:%S")}')

# Method 1: grab() default
img1 = ImageGrab.grab()
print(f'Method 1 (default): {img1.size}')

# Method 2: grab(all_screens=True)
try:
    img2 = ImageGrab.grab(all_screens=True)
    print(f'Method 2 (all_screens): {img2.size}')
    img2.save(r'D:\OpenClaw\data\.openclaw\workspace\screenshots\all_screens.png')
except Exception as e:
    print(f'Method 2 error: {e}')

# Method 3: bbox
try:
    bbox = (0, 0, 1920, 1080)
    img3 = ImageGrab.grab(bbox=bbox)
    print(f'Method 3 (bbox): {img3.size}')
except Exception as e:
    print(f'Method 3 error: {e}')

# Method 4: use mss
try:
    import mss
    with mss.mss() as sct:
        print(f'Method 4 (mss monitors): {sct.monitors}')
        img4 = sct.grab(sct.monitors[1])
        print(f'  grabbed: {img4.size}')
        from PIL import Image
        Image.frombytes('RGB', img4.size, img4.bgra, 'raw', 'BGRX').save(r'D:\OpenClaw\data\.openclaw\workspace\screenshots\mss.png')
        print('  saved mss.png')
except ImportError:
    print('Method 4: mss not installed, will install')
    import subprocess
    subprocess.run(['pip', 'install', 'mss'], capture_output=True)
    print('  installed mss')
except Exception as e:
    print(f'Method 4 error: {e}')

# Method 5: PIL + GDI forced refresh
try:
    import ctypes
    user32 = ctypes.windll.user32
    # Force screen refresh
    user32.RedrawWindow(0, None, None, 0x0085)  # RDW_INVALIDATE | RDW_UPDATENOW | RDW_ALLCHILDREN
    time.sleep(0.5)
    img5 = ImageGrab.grab()
    img5.save(r'D:\OpenClaw\data\.openclaw\workspace\screenshots\forced_refresh.png')
    print(f'Method 5 (forced refresh): {img5.size}')
except Exception as e:
    print(f'Method 5 error: {e}')

print('Done')
