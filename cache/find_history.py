import os
candidates = [
    r'D:\OpenClaw\data\.openclaw\agents\main',
    r'D:\OpenClaw\data\.openclaw\agents\main\sessions',
    r'D:\OpenClaw\data\.openclaw\agents\main\logs',
    r'C:\Users\Administrator\AppData\Roaming\openclaw',
    r'C:\Users\Administrator\AppData\Local\openclaw',
    r'D:\OpenClaw\data\.openclaw\runtime',
]
for c in candidates:
    if os.path.exists(c):
        print(f"EXISTS: {c}")
        try:
            for entry in os.listdir(c)[:20]:
                p = os.path.join(c, entry)
                size = os.path.getsize(p) if os.path.isfile(p) else '-'
                print(f"  {entry}  ({size})")
        except Exception as e:
            print(f"  ERR: {e}")
    else:
        print(f"NO: {c}")