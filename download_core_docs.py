import urllib.request, sys, io, os
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

DOCS = [
    # 我高频用的
    ('concepts/compaction.md', '上下文压缩 (Compaction)'),
    ('concepts/session.md', '会话管理 (Session)'),
    ('concepts/memory.md', '记忆系统 (Memory)'),
    ('gateway/heartbeat.md', '心跳机制 (Heartbeat)'),
    ('concepts/architecture.md', '架构 (Architecture)'),
    ('automation/cron-jobs.md', '定时任务 (Cron Jobs)'),
    ('automation/cron-vs-heartbeat.md', '定时任务 vs 心跳'),
    ('automation/hooks.md', '钩子 (Hooks)'),
    # 论坛热门相关
    ('concepts/context.md', 'Context 概念'),
    ('concepts/agent.md', 'Agent 概念'),
    ('concepts/queue.md', 'Queue 队列'),
    ('concepts/model-failover.md', '模型容错'),
    ('concepts/sessions.md', '多会话'),
    ('reference/session-management-compaction.md', '会话管理+压缩'),
    ('concepts/system-prompt.md', 'System Prompt'),
    ('diagnostics/flags.md', '诊断标志'),
]

OUT = r'D:\OpenClaw\data\.openclaw\workspace\learned'
os.makedirs(OUT, exist_ok=True)

ok = 0
fail = 0
for path, title in DOCS:
    url = f'https://raw.githubusercontent.com/jiulingyun/openclaw-cn/main/docs/{path}'
    name = path.replace('/', '_')
    outpath = os.path.join(OUT, name)
    try:
        req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
        resp = urllib.request.urlopen(req, timeout=15)
        body = resp.read().decode('utf-8', errors='replace')
        with open(outpath, 'w', encoding='utf-8') as f:
            f.write(body)
        lines = body.count('\n')
        print(f'✅ {path} ({len(body)} bytes, {lines} 行) - {title}')
        ok += 1
    except Exception as e:
        print(f'❌ {path}: {e}')
        fail += 1

print(f'\n汇总: {ok} 成功 / {fail} 失败')
print(f'目录: {OUT}')
