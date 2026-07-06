"""health_check.py - watchdog / queue_daemon / idle_evolve 三件套健康检查"""
import os, json, sys, subprocess
from datetime import datetime, timezone, timedelta

sys.stdout.reconfigure(encoding='utf-8')

HB_FILE = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
SHANGHAI = timezone(timedelta(hours=8))


def run(cmd, timeout=10):
    try:
        r = subprocess.run(cmd, shell=True, capture_output=True, text=True,
                           encoding='utf-8', errors='replace', timeout=timeout)
        return r.stdout + r.stderr
    except Exception as e:
        return f'ERROR: {e}'


def get_procs(pattern):
    cmd = (
        'powershell -NoProfile -Command "'
        'Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '
        f"'*{pattern}*'"
        ' } | Select-Object ProcessId, CreationDate, @{N=\'UptimeSec\';E={[int]((Get-Date) - $_.CreationDate).TotalSeconds}} | Format-Table -AutoSize"'
    )
    return run(cmd)


def check_heartbeat():
    if not os.path.exists(HB_FILE):
        return {'status': 'MISSING', 'age_sec': None}
    try:
        with open(HB_FILE, 'r', encoding='utf-8') as f:
            data = json.load(f)
        last_ping = datetime.fromisoformat(data['last_ping'])
        if last_ping.tzinfo is not None:
            last_ping = last_ping.replace(tzinfo=None)
        now = datetime.now(SHANGHAI).replace(tzinfo=None)
        age = (now - last_ping).total_seconds()
        status = 'OK' if age < 600 else 'STALE'
        return {'status': status, 'age_sec': int(age), 'pid': data.get('pid'), 'uptime_count': data.get('uptime_count')}
    except Exception as e:
        return {'status': 'ERROR', 'err': str(e)}


def main():
    print('=' * 50)
    print(f'  凉夏三件套健康检查 {datetime.now(SHANGHAI):%Y-%m-%d %H:%M:%S}')
    print('=' * 50)

    print('\n【watchdog】')
    print(get_procs('watchdog'))
    print('心跳:', check_heartbeat())

    print('\n【queue_daemon】')
    print(get_procs('queue_daemon'))

    print('\n【idle_evolve】')
    print(get_procs('idle_evolve'))

    print('\n【task_queue 状态】')
    r = run('python "D:\\OpenClaw\\data\\.openclaw\\workspace\\task_queue.py" list')
    print(r)


if __name__ == '__main__':
    main()