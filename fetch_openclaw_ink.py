import urllib.request, sys, io, os, re
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink'
os.makedirs(OUT, exist_ok=True)

URLs = [
    'https://open-claw.ink/',
    'https://open-claw.ink/docs',
    'https://open-claw.ink/docs/getting-started',
    'https://open-claw.ink/sitemap.xml',
    'https://open-claw.ink/robots.txt',
]

for url in URLs:
    try:
        req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
        resp = urllib.request.urlopen(req, timeout=15)
        body = resp.read().decode('utf-8', errors='replace')
        name = url.replace('https://', '').replace('http://', '').replace('/', '_').rstrip('_') or 'root'
        if not name:
            name = 'root'
        with open(os.path.join(OUT, name + '.html'), 'w', encoding='utf-8') as f:
            f.write(body)
        print(f'OK {resp.status} {len(body)}B {url}')
    except Exception as e:
        print(f'ERR {url}: {e}')