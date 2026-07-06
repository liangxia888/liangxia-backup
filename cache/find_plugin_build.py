import os
base = r'D:\OpenClaw\npm_global\node_modules\openclaw\docs'
keywords = ['building-plugins', 'sdk-overview', 'manifest']
for root, dirs, files in os.walk(base):
    for f in files:
        if f.endswith('.md'):
            for k in keywords:
                if k in f.lower():
                    path = os.path.join(root, f)
                    try:
                        size = os.path.getsize(path)
                        rel = path.replace(base, '')
                        print(f'  {rel}: {size} bytes')
                    except Exception:
                        pass