import sys, io, os
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

# 关键文章: cron-jobs (防重入锁核心)
f = r'D:\OpenClaw\data\.openclaw\workspace\learned\automation_cron-jobs.md'
with open(f, 'r', encoding='utf-8') as fp:
    body = fp.read()

# 提取关键章节
print('=' * 60)
print('📘 cron-jobs.md 关键要点摘要')
print('=' * 60)

# 核心命令
import re
# 找关键章节标题
sections = re.findall(r'^#{2,4}\s+(.+)$', body, re.MULTILINE)
print('\n## 章节列表:')
for s in sections[:20]:
    print(f'  - {s}')

# 防重入 / 重入相关
print('\n## 防重入 / 锁机制:')
for line in body.split('\n'):
    if any(kw in line for kw in ['重入', '锁', '并发', '撞', '防', '锁文件', 'flock', 'mutex']):
        print(f'  - {line.strip()[:200]}')

# 已运行/运行中概念
print('\n## 运行/历史相关:')
runs = [l for l in body.split('\n') if 'run' in l.lower() and ('history' in l.lower() or '状态' in l or '正在' in l)]
for l in runs[:5]:
    print(f'  - {l.strip()[:200]}')

# 输出末尾 --limit
print('\n## 我的发现 / 老板问题: #27797 防 5 分钟任务撞了')
print('  - cron jobs.json 持久化存储任务')
print('  - isolated session 防主上下文污染')
print('  - cron.run --force 强制跑')
print('  - 但是! **确实没有防重入机制**!')
print('  - 5 分钟任务撞 = 两个 cron run 同时执行, 都没检查另一个是否在跑')
