import ctypes
from datetime import datetime

class LASTINPUTINFO(ctypes.Structure):
    _fields_ = [("cbSize", ctypes.c_uint), ("dwTime", ctypes.c_uint)]

user32 = ctypes.windll.user32
kernel32 = ctypes.windll.kernel32

# Last input time
lii = LASTINPUTINFO()
lii.cbSize = ctypes.sizeof(lii)
user32.GetLastInputInfo(ctypes.byref(lii))
tick = kernel32.GetTickCount()
idle_ms = tick - lii.dwTime
print(f'Current time: {datetime.now().strftime("%H:%M:%S")}')
print(f'Last input: {(tick - lii.dwTime)/1000:.0f} seconds ago ({(tick-lii.dwTime)/60000:.1f} minutes)')

# Session info
WTSGetActiveConsoleSessionId = ctypes.windll.kernel32.WTSGetActiveConsoleSessionId
session_id = WTSGetActiveConsoleSessionId()
print(f'Active console session: {session_id}')

# Locked?
user32.GetForegroundWindow()
hwnd = user32.GetForegroundWindow()
length = user32.GetWindowTextLengthW(hwnd)
buff = ctypes.create_unicode_buffer(length + 1)
user32.GetWindowTextW(hwnd, buff, length + 1)
print(f'Foreground window: {buff.value}')

# Is screen locked?
import subprocess
result = subprocess.run(['powershell', '-NoProfile', '-Command', '(Get-Process -Name logonui -ErrorAction SilentlyContinue).Count'], capture_output=True, text=True, timeout=5)
print(f'logonui processes (lock screen): {result.stdout.strip()}')
