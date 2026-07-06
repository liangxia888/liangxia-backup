import os
target = r'D:\OpenClaw\npm_global\node_modules\openclaw'
print('=== dist ===')
if os.path.exists(os.path.join(target, 'dist')):
    for f in sorted(os.listdir(os.path.join(target, 'dist')))[:30]:
        print(f'  {f}')
print('=== src ===')
if os.path.exists(os.path.join(target, 'src')):
    for root, dirs, files in os.walk(os.path.join(target, 'src')):
        for f in sorted(files)[:10]:
            if 'plugin' in f.lower() or 'example' in f.lower():
                path = os.path.join(root, f)
                rel = path.replace(target + '\\', '')
                print(f'  {rel}')