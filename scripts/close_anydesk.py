import ctypes
import ctypes.wintypes

user32 = ctypes.windll.user32
EnumWindows = user32.EnumWindows
EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.wintypes.HWND, ctypes.wintypes.LPARAM)
GetWindowTextW = user32.GetWindowTextW
GetWindowTextLengthW = user32.GetWindowTextLengthW
IsWindowVisible = user32.IsWindowVisible
PostMessageW = user32.PostMessageW
WM_CLOSE = 0x0010
WM_QUIT = 0x0012

closed = []

def callback(hwnd, lparam):
    if IsWindowVisible(hwnd):
        length = GetWindowTextLengthW(hwnd)
        if length > 0:
            buff = ctypes.create_unicode_buffer(length + 1)
            GetWindowTextW(hwnd, buff, length + 1)
            title = buff.value
            if 'AnyDesk' in title or 'anydesk' in title.lower():
                PostMessageW(hwnd, WM_CLOSE, 0, 0)
                closed.append((hwnd, title))
    return True

EnumWindows(EnumWindowsProc(callback), 0)
print(f'Closed {len(closed)} AnyDesk windows:')
for hwnd, title in closed:
    print(f'  - [{hwnd}] {title}')
