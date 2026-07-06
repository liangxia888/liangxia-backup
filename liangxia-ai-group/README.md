# 凉夏 AI 群 - OpenClaw 多 Agent 系统

## 架构
```
老板（微信）→ 凉夏（主 Agent）→ 派活给 3 个子 Agent → 结果汇总 → 回老板
```

## 成员（4个 Agent）
| 角色 | 专长 | 触发词 |
|------|------|--------|
| **凉夏**（主） | 决策 + 派活 + 汇总 | 老板任何消息 |
| **写手** | 文案/报告/翻译/润色 | 写、改、翻译、润色 |
| **分析师** | 数据分析/预测/统计 | 分析、查、统计、算 |
| **程序员** | 代码/Python/自动化 | 写代码、脚本、跑程序 |

## 启动方式
```bash
# 1. 启动多 Agent 后台
python D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group\multi_agent.py

# 2. 老板微信发指令，凉夏自动派活
```

## 通讯
- 老板 ↔ 凉夏：openclaw-weixin
- 凉夏 ↔ 子 Agent：subagents（OpenClaw 原生）

## 状态
- 2026-07-03 23:11 启动
