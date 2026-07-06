import re, sys, io, os, json
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink'

def extract_flarum_data(path):
    with open(path, 'r', encoding='utf-8') as f:
        html = f.read()
    # Flarum 通常把数据存在 app.data.forum / app.data.posts 等
    m = re.search(r'var\s+app\s*=\s*(\{.*?\});', html, re.DOTALL)
    if m:
        try:
            return json.loads(m.group(1))
        except Exception as e:
            pass
    # 备用：找 JSON-LD
    m = re.search(r'<script type="application/ld\+json">(.*?)</script>', html, re.DOTALL)
    if m:
        try:
            return json.loads(m.group(1))
        except: pass
    # 找任何大块 JSON
    chunks = re.findall(r'\{[\s\S]{200,50000}?\}', html)
    results = []
    for c in chunks:
        try:
            obj = json.loads(c)
            results.append(obj)
        except: pass
    return results

for f in sorted(os.listdir(OUT)):
    if not f.startswith('d_') or not f.endswith('.html'):
        continue
    path = os.path.join(OUT, f)
    print('=' * 70)
    print(f'📄 {f}')
    print('=' * 70)
    data = extract_flarum_data(path)
    if data is None:
        print('  ❌ 无 JSON')
    elif isinstance(data, list):
        print(f'  JSON chunks: {len(data)}')
        for c in data[:2]:
            print(f'    keys: {list(c.keys())[:5] if isinstance(c, dict) else type(c).__name__}')
    elif isinstance(data, dict):
        print(f'  keys: {list(data.keys())[:8]}')