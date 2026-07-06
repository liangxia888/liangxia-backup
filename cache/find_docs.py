import os, re
target = r'D:\OpenClaw\npm_global\node_modules\openclaw\docs'
keyword = 'plugin'
print(f'searching {target} for "{keyword}":')
for root, dirs, files in os.walk(target):
    for f in files:
        if f.endswith('.md'):
            path = os.path.join(root, f)
            try:
                content = open(path, encoding='utf-8').read()
                if keyword.lower() in content.lower():
                    rel = path.replace(target, '')
                    print(f'  {rel}: {len(content)} bytes')
            except Exception:
                pass