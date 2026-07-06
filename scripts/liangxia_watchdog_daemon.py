#!/usr/bin/env python3
"""
凉夏 watchdog daemon v2 - 真发微信版
====================================
凉夏的最优决策: 加 daemon 真发微信能力
- 复用 wechat_liveness.py v2 的逻辑
- ALERT 时直接调 openclaw agent 发微信给老板
- 用企业微信 weixin channel

用法:
- python liangxia_watchdog_daemon.py
"""

import sys
import time
import signal
import threading
import subprocess
import json
import os
import re
from pathlib import Path
from datetime import datetime, timezone, timedelta

# ⭐ paths
WATCHDOG_DAEMON_LOG = Path("D:/OpenClaw/data/.openclaw/runtime/watchdog_daemon.log")
WATCHDOG_ALERTS_LOG = Path("D:/OpenClaw/data/.openclaw/runtime/watchdog_alerts.log")
MEMORY_DIR = Path("D:/OpenClaw/data/.openclaw/workspace/memory")
PLUGIN_LOG = Path("D:/OpenClaw/data/.openclaw/runtime/liangxia_heartbeat.log")
WECHAT_TARGET = "o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat"  # 老板微信 id

INTERVAL_MINUTES = 30
WARN_AFTER_MIN = 25
ALERT_AFTER_MIN = 30

# 上次 ALERT 时间（避免重复打）
LAST_ALERT_TS_FILE = Path("D:/OpenClaw/data/.openclaw/runtime/watchdog_last_alert.txt")
ALERT_COOLDOWN_MIN = 30  # ALERT 后 30 分钟内不打

TZ = timezone(timedelta(hours=8))
_shutdown = threading.Event()


def log(level, msg):
    now = datetime.now(TZ).strftime("%Y-%m-%d %H:%M:%S")
    line = f"[{now}] [{level}] {msg}\n"
    try:
        WATCHDOG_DAEMON_LOG.parent.mkdir(parents=True, exist_ok=True)
        with open(WATCHDOG_DAEMON_LOG, 'a', encoding='utf-8') as f:
            f.write(line)
    except Exception:
        pass
    try:
        sys.stdout.buffer.write(line.encode('utf-8'))
    except Exception:
        pass


def find_latest_message_id():
    """优先读 memory（最新），fallback 读 plugin log"""
    today = datetime.now(TZ).strftime("%Y-%m-%d")
    yesterday = (datetime.now(TZ) - timedelta(days=1)).strftime("%Y-%m-%d")
    for date_str in [today, yesterday]:
        memory_file = MEMORY_DIR / f"{date_str}.md"
        if memory_file.exists():
            try:
                content = memory_file.read_text(encoding='utf-8')
                pattern = re.compile(r"openclaw-weixin:(\d+)-([a-f0-9]+)")
                matches = pattern.findall(content)
                if matches:
                    ts = max(int(m[0]) for m in matches)
                    iso = datetime.fromtimestamp(ts / 1000, TZ).strftime("%Y-%m-%d %H:%M:%S")
                    return {"ts": ts, "iso": iso, "source": f"memory:{date_str}"}
            except Exception:
                pass
    if PLUGIN_LOG.exists():
        try:
            content = PLUGIN_LOG.read_text(encoding='utf-8', errors='replace')
            pattern = re.compile(r"上次发微信: (\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})")
            matches = pattern.findall(content)
            if matches:
                last_iso = matches[-1]
                dt = datetime.strptime(last_iso, "%Y-%m-%d %H:%M:%S").replace(tzinfo=TZ)
                ts = int(dt.timestamp() * 1000)
                return {"ts": ts, "iso": last_iso, "source": "plugin_log"}
        except Exception:
            pass
    return None


def get_last_alert_ts():
    """读上次 ALERT 时间戳"""
    if LAST_ALERT_TS_FILE.exists():
        try:
            content = LAST_ALERT_TS_FILE.read_text(encoding='utf-8').strip()
            return datetime.strptime(content, "%Y-%m-%d %H:%M:%S").replace(tzinfo=TZ)
        except Exception:
            pass
    return None


def set_last_alert_ts():
    """写本次 ALERT 时间戳"""
    now = datetime.now(TZ).strftime("%Y-%m-%d %H:%M:%S")
    try:
        LAST_ALERT_TS_FILE.write_text(now, encoding='utf-8')
    except Exception:
        pass


def send_wechat_alert(msg, level="ALERT"):
    """调 openclaw agent 发微信给老板"""
    text = f"❄️ [凉夏 watchdog {level}] {msg}"
    log("SEND_WECHAT", f"准备发微信: {text}")

    # 用 subprocess 调 openclaw agent
    # ⚠️ 不用 shell=True 避免注入风险
    # ⚠️ openclaw 在 PATH 里找不到，用绝对路径
    OPENCLAW_NODE = "D:/OpenClaw/npm_global/node_modules/openclaw/openclaw.mjs"
    NODE_EXE = "node"
    cmd = [
        NODE_EXE, OPENCLAW_NODE, "agent",
        "--channel", "openclaw-weixin",
        "--to", WECHAT_TARGET,
        "--message", text,
        "--deliver",
    ]

    try:
        result = subprocess.run(
            cmd,
            capture_output=True,
            timeout=60,
            text=True,
            encoding='utf-8',
            errors='replace'
        )
        log("SEND_WECHAT", f"openclaw agent exit={result.returncode}")
        if result.stdout:
            log("SEND_WECHAT", f"stdout: {result.stdout[:200]}")
        if result.stderr:
            log("SEND_WECHAT", f"stderr: {result.stderr[:200]}")
        return result.returncode == 0
    except subprocess.TimeoutExpired:
        log("SEND_WECHAT", "openclaw agent 超时")
        return False
    except Exception as e:
        log("SEND_WECHAT", f"openclaw agent 失败: {e}")
        return False


def run_check():
    """单次 check（带发微信能力）"""
    msg = find_latest_message_id()
    if not msg:
        log("ERROR", "找不到任何 messageId - 凉夏从没发过微信？")
        return None

    now_ms = int(time.time() * 1000)
    elapsed_sec = (now_ms - msg["ts"]) // 1000
    elapsed_min = elapsed_sec / 60

    info = f"上次发微信: {msg['iso']} | 距今: {elapsed_sec}s ({elapsed_min:.1f}min) | source={msg['source']}"

    if elapsed_min > ALERT_AFTER_MIN:
        log("ALERT", f"已经 {elapsed_min:.1f} 分钟没发微信！凉夏可能挂了！ {info}")

        # 写 alerts log
        try:
            with open(WATCHDOG_ALERTS_LOG, 'a', encoding='utf-8') as f:
                f.write(f"[{datetime.now(TZ).strftime('%Y-%m-%d %H:%M:%S')}] [ALERT] {info}\n")
        except Exception:
            pass

        # 检查冷却时间
        last_alert = get_last_alert_ts()
        should_send = True
        if last_alert:
            minutes_since_last = (datetime.now(TZ) - last_alert).total_seconds() / 60
            if minutes_since_last < ALERT_COOLDOWN_MIN:
                log("ALERT", f"距离上次 ALERT 才 {minutes_since_last:.1f}min，跳过发送（cooldown {ALERT_COOLDOWN_MIN}min）")
                should_send = False

        if should_send:
            set_last_alert_ts()
            text = f"已经 {elapsed_min:.1f} 分钟没发微信！凉夏可能挂了！\n\n{info}\n\n(凉夏 watchdog daemon 自动告警)"
            success = send_wechat_alert(text, level="ALERT")
            log("ALERT", f"发微信: {'成功' if success else '失败'}")
        return "ALERT"
    elif elapsed_min > WARN_AFTER_MIN:
        log("WARN", f"已经 {elapsed_min:.1f} 分钟没发微信！ {info}")
        return "WARN"
    else:
        log("OK", info)
        return "OK"


def signal_handler(signum, frame):
    log("SHUTDOWN", f"收到信号 {signum}，开始关闭 daemon...")
    _shutdown.set()


def main():
    signal.signal(signal.SIGINT, signal_handler)
    signal.signal(signal.SIGTERM, signal_handler)

    log("STARTUP", f"=== 凉夏 watchdog daemon v2 启动 === interval={INTERVAL_MINUTES}min warn={WARN_AFTER_MIN}min alert={ALERT_AFTER_MIN}min cooldown={ALERT_COOLDOWN_MIN}min")

    # 立即跑一次 baseline
    run_check()

    cycle = 1
    while not _shutdown.is_set():
        if _shutdown.wait(timeout=INTERVAL_MINUTES * 60):
            break
        cycle += 1
        log("CYCLE", f"=== 第 {cycle} 轮 check ===")
        run_check()

    log("SHUTDOWN", "=== 凉夏 watchdog daemon v2 退出 ===")


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        log("CRASH", f"daemon crashed: {e}")
        sys.exit(1)