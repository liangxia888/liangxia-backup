# bridge_runner.py
# 微信指令桥接 - Python版
# 每5秒轮询 wechat-commands.json, 执行 pending 命令

import json
import time
import os
import subprocess
import sys
from pathlib import Path
from datetime import datetime

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace')
CMD_FILE = BASE / 'wechat-commands.json'
LOG_FILE = BASE / 'wechat-command-log.txt'
RESULT_FILE = BASE / 'wechat-command-results.json'
SCREENSHOT_DIR = BASE / 'screenshots'
SCREENSHOT_DIR.mkdir(exist_ok=True)

def log(msg):
    ts = datetime.now().isoformat()
    with open(LOG_FILE, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')

def cmd_screenshot(params):
    """截屏"""
    try:
        from PIL import ImageGrab
        img = ImageGrab.grab()
        path = SCREENSHOT_DIR / f'screen-{datetime.now().strftime("%Y%m%d-%H%M%S")}.png'
        img.save(str(path))
        return {'path': str(path), 'size': f'{img.width}x{img.height}'}
    except Exception as e:
        return {'error': str(e)}

def cmd_exec(params):
    """跑命令"""
    cmd = params.get('command', '')
    try:
        result = subprocess.run(
            ['powershell.exe', '-NoProfile', '-Command', cmd],
            capture_output=True, text=True, timeout=60
        )
        return {
            'stdout': result.stdout[:2000],
            'stderr': result.stderr[:500],
            'returncode': result.returncode
        }
    except Exception as e:
        return {'error': str(e)}

def cmd_powershell(params):
    """跑 ps1 脚本"""
    script = params.get('script', '')
    try:
        result = subprocess.run(
            ['powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', script],
            capture_output=True, text=True, timeout=60
        )
        return {
            'stdout': result.stdout[:2000],
            'stderr': result.stderr[:500],
            'returncode': result.returncode
        }
    except Exception as e:
        return {'error': str(e)}

def cmd_msg(params):
    """入队消息"""
    text = params.get('text', '')
    log(f'QUEUE_MSG: {text}')
    return {'queued': text}

CMD_HANDLERS = {
    'screenshot': cmd_screenshot,
    'exec': cmd_exec,
    'powershell': cmd_powershell,
    'msg': cmd_msg,
}

def run_command(cmd):
    cmd['status'] = 'running'
    cmd['startedAt'] = datetime.now().isoformat()
    handler = CMD_HANDLERS.get(cmd.get('type'))
    if not handler:
        cmd['status'] = 'error'
        cmd['error'] = f'Unknown type: {cmd.get("type")}'
    else:
        try:
            result = handler(cmd.get('params', {}))
            cmd['result'] = result
            cmd['status'] = 'done' if 'error' not in result else 'error'
            if 'error' in result:
                cmd['error'] = result['error']
        except Exception as e:
            cmd['status'] = 'error'
            cmd['error'] = str(e)
    cmd['completedAt'] = datetime.now().isoformat()
    return cmd

def main():
    log(f'Bridge started PID={os.getpid()}')
    print(f'Bridge started PID={os.getpid()}', flush=True)
    while True:
        try:
            if CMD_FILE.exists():
                with open(CMD_FILE, 'r', encoding='utf-8-sig') as f:
                    data = json.load(f)
                commands = data.get('commands', [])
                changed = False
                for cmd in commands:
                    if cmd.get('status') == 'pending':
                        log(f"Run {cmd.get('id')} type={cmd.get('type')}")
                        run_command(cmd)
                        changed = True
                if changed:
                    with open(CMD_FILE, 'w', encoding='utf-8-sig') as f:
                        json.dump(data, f, ensure_ascii=False, indent=2)
                    with open(RESULT_FILE, 'w', encoding='utf-8-sig') as f:
                        json.dump(data, f, ensure_ascii=False, indent=2)
        except Exception as e:
            log(f'ERROR: {e}')
        time.sleep(5)

if __name__ == '__main__':
    main()
