import urllib.request, json
# 找 docs 目录
api = 'https://api.github.com/repos/jiulingyun/openclaw-cn/contents/docs'
req = urllib.request.Request(api, headers={'User-Agent': 'Mozilla/5.0'})
try:
    resp = urllib.request.urlopen(req, timeout=10)
    files = json.loads(resp.read())
    for f in files:
        if 'forum' in f['name'] or 'cron' in f['name'] or 'auto' in f['name']:
            print(f['name'], f.get('download_url', ''))
except Exception as e:
    print('ERR1:', e)

# 直接抓 main 分支
for path in ['docs/forum_post.md', 'docs/forum.md', 'docs/forum_index.md']:
    try:
        url = f'https://raw.githubusercontent.com/jiulingyun/openclaw-cn/main/{path}'
        req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
        resp = urllib.request.urlopen(req, timeout=10)
        body = resp.read().decode('utf-8', errors='replace')
        if len(body) > 100:
            print(f'=== {path} ({len(body)} bytes) ===')
            print(body[:1500])
    except Exception as e:
        print(f'{path}: {e}')
