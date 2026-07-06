import os, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink\posts'
files = sorted([f for f in os.listdir(OUT) if f.endswith('.md')],
               key=lambda x: int(x.split('.')[0]) if x.split('.')[0].isdigit() else 0)

print('=' * 70)
print('📚 open-claw.ink 论坛 20 篇精华总结')
print('=' * 70)

for f in files:
    path = os.path.join(OUT, f)
    with open(path, 'r', encoding='utf-8') as fp:
        body = fp.read()
    # 提取标题（首行 # 开头）
    title = ''
    for line in body.split('\n')[:5]:
        if line.startswith('# '):
            title = line[2:].strip()
            break
    # 字数
    chars = len(body)
    # URL
    url = ''
    for line in body.split('\n')[:5]:
        if line.startswith('URL:'):
            url = line[4:].strip()
            break
    print(f'\n【{f.split(".")[0]}】 {title[:50]}')
    print(f'   字符: {chars} | URL: {url[-50:]}')