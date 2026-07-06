import re, sys, io, os, html as htmlmod
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink'
files = sorted(os.listdir(OUT))
print(f'=== 文件清单 ({len(files)}) ===')
for f in files:
    size = os.path.getsize(os.path.join(OUT, f))
    print(f'  {size:>7}B  {f}')

# 解析每个页面，提取标题、描述、内容
def extract(path):
    with open(path, 'r', encoding='utf-8') as f:
        h = f.read()
    title = re.search(r'<title>([^<]+)</title>', h)
    desc = re.search(r'<meta[^>]+name="description"[^>]+content="([^"]+)"', h)
    # 去 script/style
    body = re.sub(r'<script[^>]*>.*?</script>', '', h, flags=re.DOTALL)
    body = re.sub(r'<style[^>]*>.*?</style>', '', body, flags=re.DOTALL)
    # 提取帖子标题和链接
    titles = re.findall(r'class="[^"]*Title[^"]*"[^>]*>([^<]+)</a>', body)
    headings = re.findall(r'<h([1-3])[^>]*>([^<]+)</h\1>', body)
    # 提取所有 .Post、.TopicBody 等内容
    posts = re.findall(r'class="[^"]*(?:Post-content|topic-body|Post|DiscussionList)[^"]*"[^>]*>(.*?)</div>', body, re.DOTALL)
    # 提取纯文本
    text = re.sub(r'<[^>]+>', ' ', body)
    text = htmlmod.unescape(text)
    text = re.sub(r'\s+', ' ', text).strip()
    return {
        'title': title.group(1) if title else '',
        'desc': desc.group(1) if desc else '',
        'text': text[:3000],
    }

print()
for f in files:
    if not f.endswith('.html'):
        continue
    print('=' * 80)
    print(f'📄 {f}')
    print('=' * 80)
    info = extract(os.path.join(OUT, f))
    print(f"标题: {info['title']}")
    print(f"描述: {info['desc']}")
    print(f"内容摘要: {info['text'][:800]}")
    print()