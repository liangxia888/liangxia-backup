import urllib.request, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

URL = 'https://raw.githubusercontent.com/jiulingyun/openclaw-cn/main/docs/automation/cron-jobs.md'
req = urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0'})
resp = urllib.request.urlopen(req, timeout=15)
body = resp.read().decode('utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\cron-jobs.md'
import os
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, 'w', encoding='utf-8') as f:
    f.write(body)
print(f'✅ 保存: {OUT} ({len(body)} bytes)')

# 提取关键句子
keywords = ['防重入', '重入锁', '重入', '隔离', 'cron', 'heartbeat']
lines = body.split('\n')
for i, line in enumerate(lines):
    for kw in keywords:
        if kw in line and len(line.strip()) > 5:
            print(f'[{i}] {line.strip()[:200]}')
            break

print(f'总行数: {len(lines)}')
