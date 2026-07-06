#!/usr/bin/env python3
"""
test_send_wechat.py - 测试 daemon 真发微信
"""
import sys
sys.path.insert(0, r"D:\OpenClaw\data\.openclaw\workspace\scripts")
from liangxia_watchdog_daemon import send_wechat_alert, log

# 真发微信
text = "【凉夏 watchdog 测试】这是 daemon 的真发微信测试！如果收到回复 1。"
log("TEST", "开始测发微信...")
success = send_wechat_alert(text, level="TEST")
log("TEST", f"结果: {'成功' if success else '失败'}")