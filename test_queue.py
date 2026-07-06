"""test_queue.py - 端到端测试任务队列"""
import os, subprocess, time, sys
sys.stdout.reconfigure(encoding='utf-8')

WORKSPACE = r'D:\OpenClaw\data\.openclaw\workspace'
TQ = f'python "{WORKSPACE}\\task_queue.py"'

def run(cmd, show=True):
    print(f'\n>>> {cmd}')
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                       encoding='utf-8', errors='replace', timeout=30)
    out = r.stdout + r.stderr
    if show and out:
        print(out, end='')
    return out

# 1. 杀所有 daemon
print('=== 杀旧 daemon ===')
run('powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"')

# 2. 清队列
run(f'{TQ} clear')

# 3. 起 daemon
print('\n=== 启动 daemon ===')
subprocess.Popen('cmd /c "D:\\OpenClaw\\data\\.openclaw\\workspace\\start_daemon.bat"',
                 shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(3)

# 4. 加 3 条任务
run(f'{TQ} add "查 clawd 论坛新帖" 8')
run(f'{TQ} add "总结今日学习" 5')
run(f'{TQ} add "查闲鱼新消息" 7')

# 5. 等 daemon 消费
print('\n=== 等 8 秒让 daemon 消费 ===')
time.sleep(8)

# 6. 看队列
run(f'{TQ} list')

# 7. 日志
print('\n=== daemon 日志 ===')
log = r'D:\OpenClaw\data\.openclaw\runtime\queue_daemon.out'
if os.path.exists(log):
    print(open(log, 'r', encoding='utf-8').read())
err = r'D:\OpenClaw\data\.openclaw\runtime\queue_daemon.err'
if os.path.exists(err):
    with open(err, 'r', encoding='utf-8') as f:
        s = f.read()
    if s.strip():
        print(f'\n=== daemon 错误 ===\n{s}')

# 8. 进程
print('\n=== daemon 进程 ===')
ps = subprocess.run(
    'powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like ''*queue_daemon*'' } | Select-Object ProcessId, Name, CreationDate | Format-Table -AutoSize"',
    shell=True, capture_output=True, text=True, encoding='utf-8', errors='replace', timeout=15)
print(ps.stdout)