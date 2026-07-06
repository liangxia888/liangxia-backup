import re, sys, io, json
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

with open(r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink\d_215-215-openclaw-agent-ri-bao-2026-06-26.html', 'r', encoding='utf-8') as f:
    h = f.read()

# Flarum 在 <script type="text/html" id="..."> 里放 Mithril 模板, 数据在 app.forum.data
# 抓所有 <script> 块
scripts = re.findall(r'<script[^>]*id="([^"]+)"[^>]*>(.*?)</script>', h, re.DOTALL)
print(f'=== {len(scripts)} script blocks ===')
for sid, body in scripts[:20]:
    print(f'\n--- id="{sid}" ({len(body)} chars) ---')
    print(body[:300])

# 看 pageContent 区域
m = re.search(r'<div class="Post-body[^"]*"[^>]*>(.*?)</div>', h, re.DOTALL)
if m:
    print(f'\n=== PostBody 找到: {len(m.group(1))} chars ===')
    print(m.group(1)[:2000])

# 看 .PostStream
m = re.search(r'<div[^>]*class="PostStream"[^>]*>(.*?)<div[^>]*class="PostStream[^"]*next"', h, re.DOTALL)
if m:
    print(f'\n=== PostStream 找到: {len(m.group(1))} chars ===')
    print(m.group(1)[:1000])