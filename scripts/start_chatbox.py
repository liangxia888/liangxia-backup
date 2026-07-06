import os
import subprocess

# 找 chatbox 文件夹
target = None
for d in os.listdir('D:\\'):
    if '新' in d:
        path = os.path.join('D:\\', d, 'chatbox')
        if os.path.isdir(path):
            target = path
            break

if not target:
    print('Chatbox folder not found')
    exit(1)

print(f'Found: {target}')
print('Files:')
for f in os.listdir(target):
    print(f'  {f}  ({os.path.getsize(os.path.join(target, f))} bytes)')

# 找 Chatbox.exe
exe_candidates = ['Chatbox.exe', 'chatbox.exe', 'ChatBox.exe']
exe = None
for name in exe_candidates:
    p = os.path.join(target, name)
    if os.path.exists(p):
        exe = p
        break

if not exe:
    print('No Chatbox exe found')
    exit(1)

print(f'Launching: {exe}')
r = subprocess.Popen([exe], cwd=target)
print(f'PID: {r.pid}')
