"""screenshot.py - 截桌面全屏（高分辨率）"""
import sys, os
from ctypes import windll
user32 = windll.user32
gdi32 = windll.gdi32

# 拿物理全屏
SM_CXSCREEN = 0
SM_CYSCREEN = 1
SM_XVIRTUALSCREEN = 76
SM_YVIRTUALSCREEN = 77
SM_CXVIRTUALSCREEN = 78
SM_CYVIRTUALSCREEN = 79

# 用 DPI aware
try:
    windll.shcore.SetProcessDpiAwareness(2)  # Per-monitor DPI awareness
except:
    pass

# 用 SetProcessDPIAware
try:
    windll.user32.SetProcessDPIAware()
except:
    pass

w = user32.GetSystemMetrics(SM_CXVIRTUALSCREEN)
h = user32.GetSystemMetrics(SM_CYVIRTUALSCREEN)
x = user32.GetSystemMetrics(SM_XVIRTUALSCREEN)
y = user32.GetSystemMetrics(SM_YVIRTUALSCREEN)

print(f'VirtualScreen: {w}x{h} at ({x},{y})', file=sys.stderr)

# 用 ctypes 截屏
import ctypes
from ctypes import wintypes

user32.GetDC.restype = wintypes.HDC
user32.GetDC.argtypes = [wintypes.HWND]
user32.ReleaseDC.argtypes = [wintypes.HWND, wintypes.HDC]

SRCCOPY = 0x00CC0020
DIB_RGB_COLORS = 0

class BITMAPINFOHEADER(ctypes.Structure):
    _fields_ = [
        ('biSize', ctypes.c_uint32),
        ('biWidth', ctypes.c_int32),
        ('biHeight', ctypes.c_int32),
        ('biPlanes', ctypes.c_uint16),
        ('biBitCount', ctypes.c_uint16),
        ('biCompression', ctypes.c_uint32),
        ('biSizeImage', ctypes.c_uint32),
        ('biXPelsPerMeter', ctypes.c_int32),
        ('biYPelsPerMeter', ctypes.c_int32),
        ('biClrUsed', ctypes.c_uint32),
        ('biClrImportant', ctypes.c_uint32),
    ]

class BITMAPINFO(ctypes.Structure):
    _fields_ = [
        ('bmiHeader', BITMAPINFOHEADER),
        ('bmiColors', ctypes.c_uint32 * 3),
    ]

hdc = user32.GetDC(0)
hdc_mem = gdi32.CreateCompatibleDC(hdc)
hbmp = gdi32.CreateCompatibleBitmap(hdc, w, h)
gdi32.SelectObject(hdc_mem, hbmp)
gdi32.BitBlt(hdc_mem, 0, 0, w, h, hdc, x, y, SRCCOPY)

# 读 pixels
bmi = BITMAPINFO()
bmi.bmiHeader.biSize = ctypes.sizeof(BITMAPINFOHEADER)
bmi.bmiHeader.biWidth = w
bmi.bmiHeader.biHeight = -h  # top-down
bmi.bmiHeader.biPlanes = 1
bmi.bmiHeader.biBitCount = 32
bmi.bmiHeader.biCompression = 0

buf = (ctypes.c_uint8 * (w * h * 4))()
gdi32.GetDIBits(hdc_mem, hbmp, 0, h, buf, ctypes.byref(bmi), DIB_RGB_COLORS)

# 清理 GDI
gdi32.DeleteObject(hbmp)
gdi32.DeleteDC(hdc_mem)
user32.ReleaseDC(0, hdc)

# 保存为 JPEG
try:
    from PIL import Image
    import io
    img = Image.frombuffer('RGBA', (w, h), bytes(buf), 'raw', 'BGRA', 0, 1)
    out = r'D:\OpenClaw\data\.openclaw\workspace\cache\desktop-full.jpg'
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.convert('RGB').save(out, 'JPEG', quality=85)
    print(f'Saved: {out} ({os.path.getsize(out)/1024:.1f}KB) {w}x{h}')
except ImportError:
    # fallback: save as BMP
    out = r'D:\OpenClaw\data\.openclaw\workspace\cache\desktop.bmp'
    with open(out, 'wb') as f:
        # BMP header
        filesize = 54 + w * h * 4
        f.write(b'BM')
        f.write(filesize.to_bytes(4, 'little'))
        f.write((0).to_bytes(4, 'little'))
        f.write((54).to_bytes(4, 'little'))
        # InfoHeader
        f.write((40).to_bytes(4, 'little'))
        f.write(w.to_bytes(4, 'little', signed=True))
        f.write(h.to_bytes(4, 'little', signed=True))
        f.write((1).to_bytes(2, 'little'))
        f.write((32).to_bytes(2, 'little'))
        f.write((0).to_bytes(4, 'little'))
        f.write((w * h * 4).to_bytes(4, 'little'))
        f.write((2835).to_bytes(4, 'little'))
        f.write((2835).to_bytes(4, 'little'))
        f.write((0).to_bytes(4, 'little'))
        f.write((0).to_bytes(4, 'little'))
        f.write(bytes(buf))
    print(f'Saved BMP: {out} ({os.path.getsize(out)/1024/1024:.1f}MB) {w}x{h}')