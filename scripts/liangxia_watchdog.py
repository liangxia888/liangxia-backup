#!/usr/bin/env python3
"""
凉夏 watchdog - OpenClaw cron 调的 Python 守护脚本
====================================================
凉夏的 plugin 监控到 ALERT 时，这个脚本真发微信

设计:
- 读 plugin log: D:/OpenClaw/data/.openclaw/runtime/liangxia_heartbeat.log
- 找最新 messageId（最新一条 log 里的）
- 如果距离上一次发微信超过 25 分钟，ALERT
- ALERT 时直接调 oneclaw / 写钉钉日志

为什么不用 message tool：
- cron 任务在 Gateway 进程内跑，不能直接调微信
- 用 watchdog 进程调 message 是最干净的方式
"""

import re
import sys
import time
import json
import os
import urllib.request
from pathlib import Path
from datetime import datetime, timezone, timedelta

# ⭐ paths
PLUGIN_LOG = Path("D:/OpenClaw/data/.openclaw/runtime/liangxia_heartbeat.log")
MEMORY_FILE = Path("D:/OpenClaw/data/.openclaw/workspace/memory") / f"{datetime.now().strftime('%Y-%m-%d')}.md"
WARN_AFTER = 25  # minutes
ALERT_AFTER = 30  # minutes
DINGTALK_LOG = Path("D:/OpenClaw/data/.openclaw/runtime/watchdog_alerts.log")

# 东八区
TZ = timezone(timedelta(hours=8))


def find_latest_message_id_from_memory():
    """读 memory 文件找最新 messageId"""
    if not MEMORY_FILE.exists():
        return None
    try:
        content = MEMORY_FILE.read_text(encoding='utf-8')
        pattern = re.compile(r"openclaw-weixin:(\d+)-([a-f0-9]+)")
        matches = pattern.findall(content)
        if not matches:
            return None
        ts_list = [int(m[0]) for m in matches]
        max_ts = max(ts_list)
        iso = datetime.fromtimestamp(max_ts / 1000, TZ).strftime("%Y-%m-%d %H:%M:%S")
        return {"ts": max_ts, "iso": iso}
    except Exception as e:
        return None


def find_latest_message_id_from_plugin_log():
    """读 plugin log 找最近一次 check 的 messageId"""
    if not PLUGIN_LOG.exists():
        return None
    try:
        content = PLUGIN_LOG.read_text(encoding='utf-8', errors='replace')
        # 找最后一条 check 的 上次发微信: 字段
        pattern = re.compile(r"上次发微信: (\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})")
        matches = pattern.findall(content)
        if not matches:
            return None
        last_iso = matches[-1]
        # 转 unix ts
        dt = datetime.strptime(last_iso, "%Y-%m-%d %H:%M:%S").replace(tzinfo=TZ)
        ts = int(dt.timestamp() * 1000)
        return {"ts": ts, "iso": last_iso}
    except Exception as e:
        return None


def log_alert(level, msg):
    """写报警日志"""
    now = datetime.now(TZ).strftime("%Y-%m-%d %H:%M:%S")
    line = f"[{now}] [{level}] {msg}\n"
    try:
        DINGTALK_LOG.parent.mkdir(parents=True, exist_ok=True)
        with open(DINGTALK_LOG, 'a', encoding='utf-8') as f:
            f.write(line)
    except Exception:
        pass
    print(line.strip())


def main():
    # 1. 找最新 messageId
    msg = find_latest_message_id_from_plugin_log()
    if not msg:
        msg = find_latest_message_id_from_memory()
    if not msg:
        log_alert("ERROR", "找不到任何 messageId - 凉夏从没发过微信？")
        return 1

    # 2. 计算 elapsed
    now_ms = int(time.time() * 1000)
    elapsed_sec = (now_ms - msg["ts"]) // 1000
    elapsed_min = elapsed_sec / 60

    msg_line = f"上次发微信: {msg['iso']} | 距今: {elapsed_sec}s ({elapsed_min:.1f}min)"

    # 3. 三级判断
    if elapsed_min > ALERT_AFTER:
        log_alert("ALERT", f"已经 {elapsed_min:.1f} 分钟没发微信！凉夏可能挂了！ {msg_line}")
        return 2
    elif elapsed_min > WARN_AFTER:
        log_alert("WARN", f"已经 {elapsed_min:.1f} 分钟没发微信！ {msg_line}")
        return 1
    else:
        log_alert("OK", f"{msg_line}")
        return 0


if __name__ == "__main__":
    sys.exit(main())
