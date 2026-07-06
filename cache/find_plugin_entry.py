import os
target = r'D:\OpenClaw\npm_global\node_modules\openclaw\dist\plugin-sdk'
for f in sorted(os.listdir(target)):
    if 'entry' in f.lower() or 'plugin' in f.lower():
        print(f)