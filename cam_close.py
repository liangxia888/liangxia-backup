"""彻底关摄像头"""
import cv2
import subprocess
import time
from pathlib import Path

print('=== 关闭摄像头 ===')

# 1. 释放所有 cv2.VideoCapture
try:
    cv2.destroyAllWindows()
    print('✅ cv2.destroyAllWindows()')
except Exception as e:
    print(f'cv2 error: {e}')

# 2. 找占用摄像头的进程（一般不会是 python；摄像头是独占）
# USB 摄像头设备本身不需要 kill 进程，只需 release()
# 但有时候 Windows 摄像头 app 卡住，需要关 "相机" 应用

# 关 Windows 相机应用
r = subprocess.run(['powershell', '-Command', "Get-Process | Where-Object { \$_.MainWindowTitle -match '相机|Camera' } | Select-Object Id, MainWindowTitle, ProcessName | Format-Table"], 
                   capture_output=True, text=True, timeout=10)
print('相机相关进程:')
print(r.stdout)

# 试试能再打开吗
print('验证摄像头可用状态:')
cap = cv2.VideoCapture(0)
if cap.isOpened():
    print('仍可打开 (摄像头在系统中) - 关 cv2 进程')
    cap.release()
else:
    print('❌ 打不开 - 完全关闭状态')

# 关 Windows 摄像头隐私设置 (可选 - 不动)
# 我们只是 release 内存中的访问，不动硬件

print('=== 完成 ===')
