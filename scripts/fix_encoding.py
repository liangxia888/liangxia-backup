import re
for f in [
    r'D:\OpenClaw\data\.openclaw\workspace\scripts\bridge_runner.py',
    r'D:\OpenClaw\data\.openclaw\workspace\scripts\enqueue.py',
]:
    s = open(f, encoding='utf-8').read()
    s2 = s.replace("encoding='utf-8'", "encoding='utf-8-sig'")
    if s != s2:
        open(f, 'w', encoding='utf-8').write(s2)
        print(f'Fixed: {f}')
    else:
        print(f'No change: {f}')
