import os
target = r'D:\OpenClaw\npm_global\node_modules\openclaw'
if os.path.exists(target):
    items = sorted(os.listdir(target))
    for item in items[:30]:
        path = os.path.join(target, item)
        marker = '/' if os.path.isdir(path) else ''
        print(f'  {item}{marker}')
else:
    print('path not found')