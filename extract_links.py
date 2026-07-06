import re, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

with open(r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink\open-claw.ink.html', 'r', encoding='utf-8') as f:
    html = f.read()

# 提取所有链接
links = re.findall(r'href="([^"]+)"', html)
internal = set()
external = set()
for l in links:
    if l.startswith('http'):
        external.add(l)
    elif l.startswith('/') or l.startswith('#') or l == '' or l.startswith('./'):
        internal.add(l)
    elif not l.startswith('mailto:') and not l.startswith('tel:'):
        internal.add(l)

print(f'=== 内部链接 ({len(internal)}) ===')
for l in sorted(internal)[:40]:
    print(f'  {l}')

print(f'\n=== 外部链接 ({len(external)}) ===')
for l in sorted(external)[:30]:
    print(f'  {l}')

# 提取页面标题和元数据
title = re.search(r'<title>([^<]+)</title>', html)
desc = re.search(r'<meta[^>]+name="description"[^>]+content="([^"]+)"', html)
keywords = re.search(r'<meta[^>]+name="keywords"[^>]+content="([^"]+)"', html)
print(f'\n=== 标题: {title.group(1) if title else "无"} ===')
print(f'描述: {desc.group(1) if desc else "无"}')
print(f'关键词: {keywords.group(1) if keywords else "无"}')

# 提取所有文本（去 HTML）
text = re.sub(r'<script[^>]*>.*?</script>', '', html, flags=re.DOTALL)
text = re.sub(r'<style[^>]*>.*?</style>', '', text, flags=re.DOTALL)
text = re.sub(r'<[^>]+>', ' ', text)
text = re.sub(r'\s+', ' ', text).strip()
print(f'\n=== 页面文字摘要 (前 1500) ===')
print(text[:1500])

# 检查是否 SPA（有 __NEXT_DATA__ 或 vite hash map）
if '__NEXT_DATA__' in html:
    print('\n[INFO] Next.js SPA')
if '__VP_HASH_MAP__' in html:
    print('[INFO] VitePress SPA')
if '<div id="app"></div>' in html:
    print('[INFO] Vue SPA')