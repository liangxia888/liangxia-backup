import os, re

entry_path = r'D:\OpenClaw\npm_global\node_modules\openclaw\dist\entry.js'
with open(entry_path) as f:
    entry_content = f.read()

refs = set(re.findall(r'\./([a-z-]+-[A-Za-z0-9_-]{8,}\.js)', entry_content))
print(f'entry.js 引用了 {len(refs)} 个 hash 文件')

dist_dir = r'D:\OpenClaw\npm_global\node_modules\openclaw\dist'
missing = []
for ref in refs:
    path = os.path.join(dist_dir, ref)
    if not os.path.exists(path):
        missing.append(ref)

print(f'缺失 {len(missing)} 个:')
for m in missing:
    print(f'  X {m}')