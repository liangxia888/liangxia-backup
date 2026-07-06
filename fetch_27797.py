import urllib.request, re, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

url = 'https://clawd.org.cn/forum/post/27797'
req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
resp = urllib.request.urlopen(req, timeout=15)
html = resp.read().decode('utf-8', errors='replace')
print(f'HTML: {len(html)} bytes')

# 保存到文件
with open(r'D:\OpenClaw\data\.openclaw\workspace\forum_27797.html', 'w', encoding='utf-8') as f:
    f.write(html)

# 提取所有文章内容
m = re.search(r'<article[^>]*>(.*?)</article>', html, re.DOTALL)
if m:
    body = m.group(1)
    print('article found:', len(body))
    body = re.sub(r'<style[^>]*>.*?</style>', '', body, flags=re.DOTALL)
    body = re.sub(r'<script[^>]*>.*?</script>', '', body, flags=re.DOTALL)
    body = re.sub(r'<[^>]+>', '\n', body)
    body = re.sub(r'&lt;', '<', body)
    body = re.sub(r'&gt;', '>', body)
    body = re.sub(r'&amp;', '&', body)
    body = re.sub(r'&quot;', '"', body)
    body = re.sub(r'\n\s*\n+', '\n', body).strip()
    print(body[:8000])
