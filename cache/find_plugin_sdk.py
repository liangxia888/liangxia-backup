import os
# 查 plugin-sdk 实际位置
paths_to_check = [
    r'D:\OpenClaw\npm_global\node_modules\openclaw\dist\plugin-sdk',
    r'D:\OpenClaw\npm_global\node_modules\openclaw\src\plugin-sdk',
    r'D:\OpenClaw\npm_global\node_modules\openclaw\plugin-sdk',
]
for p in paths_to_check:
    if os.path.exists(p):
        print(f'EXIST: {p}')
        for f in sorted(os.listdir(p))[:10]:
            print(f'   {f}')
    else:
        print(f'NOT EXIST: {p}')

# 找 package.json 中的 exports
pkg_path = r'D:\OpenClaw\npm_global\node_modules\openclaw\package.json'
if os.path.exists(pkg_path):
    import json
    with open(pkg_path) as f:
        pkg = json.load(f)
    if 'exports' in pkg:
        print('=== package.json exports ===')
        for k, v in list(pkg['exports'].items())[:20]:
            print(f'  {k}: {v}')