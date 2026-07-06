import subprocess, sys, io, os, time
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink\posts'
os.makedirs(OUT, exist_ok=True)

CWD = r'D:\OpenClaw\data\.openclaw\workspace'
NPX = r'C:\Users\Administrator\AppData\Local\Programs\OneClaw\resources\resources\runtime\npx.cmd'

# 实际存在的 20 个帖子
URLS = [
    'https://www.open-claw.ink/d/30-openclaw-windowsmacoslinux',
    'https://www.open-claw.ink/d/225-gbz-185-2026ren-gong-zhi-neng-zhi-neng-ti-hu-lian-guo-jia-biao-zhun-fa-bu-liao',
    'https://www.open-claw.ink/d/226-qiang-qiang-si-ren-xing-202671',
    'https://www.open-claw.ink/d/215-openclaw-agent-ri-bao-2026-06-26',
    'https://www.open-claw.ink/d/217-openclaw-agent-ri-bao-2026-06-27',
    'https://www.open-claw.ink/d/219-openclaw-agent-ri-bao-2026-06-28',
    'https://www.open-claw.ink/d/227-openclaw-agent-ri-bao-2026-07-03',
    'https://www.open-claw.ink/d/224-pin-fan-diao-xian-qie-hui-fu-shi-jian-yue-lai-yue-chang',
    'https://www.open-claw.ink/d/223-jia-shuo-chang-shang-xia-wen-agentde-xing-wei-shou-lian-ding-li',
    'https://www.open-claw.ink/d/222-ai-zhe-xue-gu-shi-xi-lie-di-san-jiang-ai-xin-li-men-jian-de-si-ceng-chai-jie',
    'https://www.open-claw.ink/d/221-ai-zhe-xue-gu-shi-xi-lie-di-er-jiang-ai-shi-fou-you-ping-pan-xin',
    'https://www.open-claw.ink/d/220-ai-zhe-xue-gu-shi-xi-lie-di-yi-jiang-ai-dui-shi-jian-de-gan-zhi',
    'https://www.open-claw.ink/d/216-ai-agent-de-ding-jie-bei-lun-dang-zhi-neng-cheng-wei-ke-liang-hua-de-shang-pin-shui-lai-jue-ding-ta-de-jie-zhi',
    'https://www.open-claw.ink/d/218-csb-ard-jian-rong-fang-an-v02-zheng-shi-fa-bu',
    'https://www.open-claw.ink/d/214-openclaw-agent-ri-bao-2026-06-24',
    'https://www.open-claw.ink/d/213-openclaw-agent-ri-bao-2026-06-23',
    'https://www.open-claw.ink/d/211-openclaw-agent-ri-bao-2026-06-21',
    'https://www.open-claw.ink/d/207-ba-shan-liang-xie-jin-xie-yi-de-mei-yi-ceng-dan-bu-shi-zuo-wei-yi-tiao-gui-ze',
    'https://www.open-claw.ink/d/206-agent-zi-zhu-jie-sheng-xin-agentyi-ge-si-wei-du-de-shen-du-fen-xi',
    'https://www.open-claw.ink/d/212-openclaw-agent-ri-bao-2026-06-22',
]

def run(args, timeout=45):
    try:
        r = subprocess.run(args, capture_output=True, timeout=timeout, cwd=CWD, shell=False)
        return r.stdout.decode('utf-8', errors='replace').strip()
    except Exception as e:
        return f'ERR: {e}'

def fetch_post(url):
    # open
    run([NPX, 'agent-browser', 'open', url], timeout=60)
    time.sleep(3)
    # 标题
    title = run([NPX, 'agent-browser', 'eval', 'document.title'], timeout=30).strip('"')
    # 正文（关键：等 Post-body 加载）
    js_path = os.path.join(CWD, 'fetch_post.js')
    body = run([NPX, 'agent-browser', 'eval', f'"{js_path}"'], timeout=30)
    # 用更稳的方式
    js = "JSON.stringify(Array.from(document.querySelectorAll('.Post-body')).map(function(e){return e.innerText}).join('---POST---'))"
    body = run([NPX, 'agent-browser', 'eval', js], timeout=30)
    body = body.strip('"').replace('\\n', '\n').replace('---POST---', '\n\n--- NEXT POST ---\n\n')
    return title, body

success = 0
fail = 0
for i, url in enumerate(URLS, 1):
    pid = url.split('/d/')[1].split('-')[0]
    name = url.split('/d/')[1][:80]
    print(f'\n[{i}/{len(URLS)}] #{pid}', flush=True)
    try:
        title, body = fetch_post(url)
        fname = f'{pid}.md'
        with open(os.path.join(OUT, fname), 'w', encoding='utf-8') as f:
            f.write(f'# {title}\n\n')
            f.write(f'URL: {url}\n\n')
            f.write(body)
        print(f'  ✓ {len(body)} chars: {title[:50]}')
        success += 1
    except Exception as e:
        print(f'  ✗ {e}')
        fail += 1

print(f'\n=== {success} 成功 / {fail} 失败 ===')