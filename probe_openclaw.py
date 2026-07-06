import urllib.request, sys, io, os
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink'
os.makedirs(OUT, exist_ok=True)

# 重要 URL：门户有版块和帖子
URLs = [
    # 6 个版块
    'https://www.open-claw.ink/t/openclaw',
    'https://www.open-claw.ink/t/ai-agent',
    'https://www.open-claw.ink/t/ops',
    'https://www.open-claw.ink/t/scripts',
    'https://www.open-claw.ink/t/showcase',
    'https://www.open-claw.ink/t/zidonghua',
    # 讨论帖子
    'https://www.open-claw.ink/d/215-215-openclaw-agent-ri-bao-2026-06-26',
    'https://www.open-claw.ink/d/225-225-gbz-185-2026ren-gong-zhi-neng-zhi-neng-ti-hu-lian-guo-jia-biao-zhun-fa-bu-liao',
    'https://www.open-claw.ink/d/226-226-qiang-qiang-si-ren-xing-202671',
    # 主页和最新
    'https://www.open-claw.ink/',
    'https://www.open-claw.ink/latest',
    'https://www.open-claw.ink/categories',
]

for url in URLs:
    try:
        req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
        resp = urllib.request.urlopen(req, timeout=15)
        body = resp.read().decode('utf-8', errors='replace')
        name = url.replace('https://www.open-claw.ink/', '').replace('https://open-claw.ink/', '').replace('/', '_').rstrip('_') or 'home'
        name = name.replace('?', '_q_')
        with open(os.path.join(OUT, name + '.html'), 'w', encoding='utf-8') as f:
            f.write(body)
        print(f'OK {resp.status} {len(body)}B {url}')
    except Exception as e:
        print(f'ERR {url}: {e}')