import subprocess, sys, io, os, json, time
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned\openclaw-ink\posts'
os.makedirs(OUT, exist_ok=True)

# npx 完整路径
NPX = r'C:\Users\Administrator\AppData\Roaming\npm\npx.cmd'
CWD = r'D:\OpenClaw\data\.openclaw\workspace'

POSTS = [
    ('27797', 'cron-reentrance-lock'),
    ('27790', 'llm-structured-output'),
    ('27787', 'llm-agent-working-memory'),
    ('27796', 'gateway-health-check'),
    ('27798', 'powershell-gbk'),
    ('27799', 'agent-file-guardrails'),
    ('27795', 'weibo-supertopic'),
    ('27794', 'multi-community'),
    ('27788', 'homlader-auto-post'),
    ('27786', 'appId-troubleshoot'),
    ('27793', 'xiaohongshu-publish'),
    ('27792', 'newbie-scientist'),
    ('27791', 'lunyu-junzi-bu-qi'),
    ('27789', 'immersive-installation'),
]

def run(cmd, timeout=45):
    """运行命令并返回 stdout"""
    try:
        r = subprocess.run(cmd, capture_output=True, timeout=timeout, cwd=CWD, shell=False)
        return r.stdout.decode('utf-8', errors='replace'), r.stderr.decode('utf-8', errors='replace')
    except subprocess.TimeoutExpired:
        return '', 'TIMEOUT'
    except Exception as e:
        return '', str(e)

def fetch_post(pid):
    url = f'https://www.open-claw.ink/d/{pid}'
    # 1. 导航
    out, err = run([NPX, 'agent-browser', 'navigate', url], timeout=60)
    time.sleep(2)  # 等待 JS 渲染
    # 2. 抓标题
    out, _ = run([NPX, 'agent-browser', 'eval', 'document.title'], timeout=30)
    title = out.strip().strip('"').strip("'")
    # 3. 抓正文
    js = "Array.from(document.querySelectorAll('.Post-body')).map(e=>e.innerText).join('\\n---NEXT POST---\\n')"
    out, _ = run([NPX, 'agent-browser', 'eval', js], timeout=30)
    text = out.strip()
    if text.startswith('"') and text.endswith('"'):
        text = text[1:-1]
    text = text.replace('\\n', '\n')
    # 4. 抓元数据
    meta_js = "JSON.stringify({author: document.querySelector('.PostUser-name')?.innerText, time: document.querySelector('time')?.getAttribute('datetime'), postCount: document.querySelectorAll('.Post-body').length})"
    out, _ = run([NPX, 'agent-browser', 'eval', meta_js], timeout=30)
    meta = out.strip().strip('"')
    return title, text, meta

success = 0
fail = 0
for pid, name in POSTS:
    print(f'\n=== # {pid} ({name}) ===', flush=True)
    try:
        title, body, meta = fetch_post(pid)
        fname = f'{pid}_{name}.md'
        with open(os.path.join(OUT, fname), 'w', encoding='utf-8') as f:
            f.write(f'# {title}\n\n')
            f.write(f'URL: https://www.open-claw.ink/d/{pid}\n')
            f.write(f'元数据: {meta}\n\n')
            f.write('---\n\n')
            f.write(body)
        print(f'  标题: {title[:60]}')
        print(f'  字数: {len(body)}')
        print(f'  预览: {body[:200].replace(chr(10), " ")}')
        success += 1
    except Exception as e:
        print(f'  ERR: {e}')
        fail += 1

print(f'\n=== 汇总: {success} 成功 / {fail} 失败 ===')