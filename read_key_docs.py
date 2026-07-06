import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

docs = [
    'gateway_heartbeat.md',
    'concepts_compaction.md', 
    'concepts_memory.md',
    'concepts_architecture.md',
]
for d in docs:
    f = rf'D:\OpenClaw\data\.openclaw\workspace\learned\{d}'
    print('=' * 70)
    print(f'📘 {d}')
    print('=' * 70)
    with open(f, 'r', encoding='utf-8') as fp:
        body = fp.read()
    # 只输出前 2500 字
    print(body[:2500])
    print(f'\n[... 总长 {len(body)} 字节]\n')
