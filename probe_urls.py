import urllib.request
urls = [
    'https://clawd.org.cn/forum/post/27797',
    'https://clawd.org.cn/forum/p/27797',
    'https://clawd.org.cn/forum/t/27797',
    'https://clawd.org.cn/post/27797',
    'https://clawd.org.cn/topic/27797',
    'https://clawd.org.cn/forum/?id=27797',
    'https://clawd.org.cn/forum/topic.php?id=27797',
]
for u in urls:
    try:
        req = urllib.request.Request(u, headers={'User-Agent': 'Mozilla/5.0'})
        resp = urllib.request.urlopen(req, timeout=10)
        print(f'{resp.status} {len(resp.read())} {u}')
    except urllib.error.HTTPError as e:
        print(f'{e.code} {u}')
    except Exception as e:
        print(f'ERR {u}: {e}')
