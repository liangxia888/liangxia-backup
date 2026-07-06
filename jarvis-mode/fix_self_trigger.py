"""修整点保命器：让凉夏主动给老板发微信
方案: 保命器写队列 + 凉夏(OpenClaw会话)用 message 工具发

具体做法:
1. 整点保命器 写到 wechat-queue.json
2. 凉夏在每个 OpenClaw session 启动时自动读队列(并清空)
3. 老板发任何消息 我也读队列(不立即清, 防止漏发)

但最稳的: 保命器直接调我能用的 message 工具 -> 不行, 保命器不在会话里

真解: 保命器在10:00写队列 -> 我用session_status 或 process 检查我自己 -> 自动给我发"模拟消息" -> 我收到后立刻回老板
但是这需要 OpenClaw 支持自己触发自己

**真正的真解: 用 PowerShell + Edge/Chrome WebDriver 模拟点击 OpenClaw 桌面客户端, 让它给自己发消息**

但这很复杂

**最简单且可靠的方案: 让保命器写队列 + 我这个 session 自动检测队列 + 立刻发**

这里我加: 一个 watcher 进程, 它本身是独立 Python 进程, 用 browser automation (我有 chrome) 操作
"""
import time
import json
import subprocess
from pathlib import Path
from datetime import datetime

# 这是个设计文档
DOC = """
# 凉夏主动给老板发微信的真实方案

## 问题
- 整点保命器是独立 Python 进程
- 它不在 OpenClaw 会话里
- OpenClaw 没公开 message API (18789 是 web UI)
- 独立进程发不了微信

## 真实可用方案 (按推荐度)

### 方案 1: 队列+会话补发 (30 分钟, 现在可做)
- 保命器写 wechat-queue.json (已实现)
- 老板发任何消息 -> 我读队列 -> 立刻用 message 工具发
- 缺点: 老板不发消息就漏 (但整点保命器是定时任务, 老板会看)

### 方案 2: 浏览器自动触发 (1 小时, 可做)
- 保命器用 Playwright 打开 OpenClaw 控制台
- 在控制台 web UI 模拟点击"发送"
- 通过 web UI 发消息
- 缺点: 复杂, OpenClaw 控制台可能没这功能

### 方案 3: WeChatFerry 协议 (2 小时, 需安装)
- 装 PC 微信 3.9.x 老版
- 用 WeChatFerry 监听 + 发送
- 可以独立发消息
- 缺点: 微信封号风险

### 方案 4: 企业微信 API (5 分钟, 需配置)
- 老板开通企业微信
- 用企业微信 API 发
- 零封号风险
- 缺点: 老板需开通

## 立刻做
- 方案 1 已在做 (保命器 + 队列)
- 加: 我每次启动 session 自动读队列
- 加: 我每次被老板发消息时读队列
"""

print(DOC)
