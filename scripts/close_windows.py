import subprocess
import ctypes
import ctypes.wintypes

# 找所有标题含"控制"或"Control Panel"的窗口并关闭
user32 = ctypes.windll.user32
EnumWindows = user32.EnumWindows
EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.wintypes.HWND, ctypes.wintypes.LPARAM)
GetWindowTextW = user32.GetWindowTextW
GetWindowTextLengthW = user32.GetWindowTextLengthW
IsWindowVisible = user32.IsWindowVisible
PostMessageW = user32.PostMessageW
WM_CLOSE = 0x0010

closed = []

def callback(hwnd, lparam):
    if IsWindowVisible(hwnd):
        length = GetWindowTextLengthW(hwnd)
        if length > 0:
            buff = ctypes.create_unicode_buffer(length + 1)
            GetWindowTextW(hwnd, buff, length + 1)
            title = buff.value
            if '控制' in title or 'Control Panel' in title or '所有控制面板项' in title:
                PostMessageW(hwnd, WM_CLOSE, 0, 0)
                closed.append((hwnd, title))
    return True

EnumWindows(EnumWindowsProc(callback), 0)
print(f'Closed {len(closed)} windows:')
for hwnd, title in closed:
    print(f'  - {title}')

# 也试通过 taskkill 关 explorer 可能打开的 CPL 窗口
r = subprocess.run(['taskkill', '/F', '/FI', 'WINDOWTITLE eq 所有控制面板项*'], capture_output=True, text=True)
print('taskkill:', r.stdout.strip() or r.stderr.strip() or 'no match')
