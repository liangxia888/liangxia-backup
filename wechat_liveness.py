# -*- coding: utf-8 -*-
"""
wechat_liveness.py v2 - 动态 baseline
老板 19:59 修复：上版 baseline 静态写 16:28 → 永远误报
v2: 启动时读 memory/2026-07-05.md 找最新 messageId 算 baseline
"""
import os, sys, json, time, datetime, re

WORKSPACE = r'D:\OpenClaw\data\.openclaw\workspace'
RUNTIME = r'D:\OpenClaw\data\.openclaw\runtime'
MEMORY_FILE = os.path.join(WORKSPACE, 'memory', '2026-07-05.md')
LOG_FILE = os.path.join(RUNTIME, 'wechat_liveness.log')
STATE_FILE = os.path.join(RUNTIME, 'wechat_liveness.json')

# 阈值 (秒): 多久没发微信就报警
ALERT_THRESHOLD = 1800   # 30 分钟
WARN_THRESHOLD = 1500    # 25 分钟

def now():
    return datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

def log(msg):
    line = f'[{now()}] {msg}'
    try:
        sys.stdout.buffer.write((line + '\n').encode('utf-8'))
        sys.stdout.buffer.flush()
    except Exception:
        pass
    try:
        with open(LOG_FILE, 'a', encoding='utf-8') as f:
            f.write(line + '\n')
    except Exception:
        pass

def find_latest_message():
    """从 memory file 找最近一个 messageId 的时间"""
    if not os.path.exists(MEMORY_FILE):
        log('memory file 不存在')
        return None
    try:
        content = open(MEMORY_FILE, encoding='utf-8').read()
        pattern = r'openclaw-weixin:(\d+)-([a-f0-9]+)'
        matches = re.findall(pattern, content)
        if not matches:
            log('memory file 里没有 messageId')
            return None
        # 找时间戳最大的
        latest_ts = max(int(m[0]) for m in matches)
        dt = datetime.datetime.fromtimestamp(latest_ts / 1000)
        baseline = dt.strftime('%Y-%m-%d %H:%M:%S')
        log(f'从 memory 找到最近 messageId: ts={latest_ts} -> baseline={baseline}')
        return baseline
    except Exception as e:
        log(f'解析 memory 失败: {e}')
        return None

def load_state():
    if os.path.exists(STATE_FILE):
        try:
            return json.load(open(STATE_FILE, 'r', encoding='utf-8'))
        except Exception:
            pass
    return {
        'last_wechat_send': None,
        'last_check': None,
        'alerts_sent': 0,
        'cycle': 0,
        'baseline_source': None
    }

def save_state(s):
    s['last_check'] = now()
    with open(STATE_FILE, 'w', encoding='utf-8') as f:
        json.dump(s, f, ensure_ascii=False, indent=2)

def main():
    log(f'=== wechat_liveness v2 启动 ===')
    log(f'动态 baseline: 从 {MEMORY_FILE} 读')

    # 动态 baseline
    baseline = find_latest_message()
    state = load_state()
    state['last_wechat_send'] = baseline or state.get('last_wechat_send', '2026-07-05 16:00:00')
    state['baseline_source'] = 'memory_file' if baseline else 'fallback'
    state['alerts_sent'] = 0
    log(f'最终 baseline: {state["last_wechat_send"]} (source={state["baseline_source"]})')
    save_state(state)

    cycle = 0
    while True:
        try:
            cycle += 1
            last_send = state['last_wechat_send']
            try:
                last_dt = datetime.datetime.strptime(last_send, '%Y-%m-%d %H:%M:%S')
                elapsed = (datetime.datetime.now() - last_dt).total_seconds()
            except Exception:
                elapsed = 99999

            log(f'[#{cycle}] 上次发微信: {last_send} | 距今: {elapsed:.0f}s ({elapsed/60:.1f}min)')

            # 检查最新 message
            new_baseline = find_latest_message()
            if new_baseline and new_baseline != last_send:
                log(f'[#1] 检测到新 message! baseline: {last_send} -> {new_baseline}')
                state['last_wechat_send'] = new_baseline
                state['alerts_sent'] = 0
                last_send = new_baseline
                # 重算 elapsed
                last_dt = datetime.datetime.strptime(new_baseline, '%Y-%m-%d %H:%M:%S')
                elapsed = (datetime.datetime.now() - last_dt).total_seconds()

            # 超过 25 分钟未发：warn
            if elapsed > WARN_THRESHOLD and elapsed < ALERT_THRESHOLD:
                log(f'[WARN] 已经 {elapsed/60:.1f} 分钟没发微信！25 分钟内有漏发风险')

            # 超过 30 分钟：alert
            if elapsed > ALERT_THRESHOLD:
                state['alerts_sent'] += 1
                log(f'[ALERT] 已经 {elapsed/60:.1f} 分钟没发微信！老板在漏看！')

            state['cycle'] = cycle
            save_state(state)
            time.sleep(300)  # 5 分钟循环
        except KeyboardInterrupt:
            log('用户中断')
            break
        except Exception as e:
            log(f'[ERROR] {e}')
            time.sleep(60)

if __name__ == '__main__':
    main()
