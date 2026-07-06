# Learnings

Corrections, insights, and knowledge gaps captured during development.

**Categories**: correction | insight | knowledge_gap | best_practice

---

## [LRN-20260611-007] best_practice

**Logged**: 2026-06-11T17:19:00+08:00
**Priority**: critical
**Status**: resolved
**Area**: config

### Summary
安装和存储优先用D盘

### Details
C盘67.9GB紧张，D盘916.6GB充裕。所有安装、缓存、数据文件优先放D盘。

### Suggested Action
- 技能安装: D:\OpenClaw\data\.openclaw\workspace\skills\
- 缓存文件: D:\OpenClaw\data\.openclaw\workspace\cache\
- 数据文件: D:\OpenClaw\data\.openclaw\workspace\data\
- Python包: 用pip --target指定D盘路径

### Metadata
- Source: user_feedback
- Tags: disk, storage, d-drive

---

## [LRN-20260611-006] best_practice

**Logged**: 2026-06-11T17:15:00+08:00
**Priority**: critical
**Status**: pending
**Area**: backend

### Summary
响应速度优化：减少工具调用次数

### Details
老板反馈对话等待时间太久。主要原因：
1. 浏览器工具每次2-3秒
2. 多次读文件再回复
3. 工具调用太分散

### Suggested Action
1. 批量操作：一次工具调用做多件事
2. 缓存数据：常用数据存内存
3. 精简回复：少说多做
4. 并行执行：独立任务同时跑
5. 连通性持续优化：每次对话都要比上次更快

### Metadata
- Source: user_feedback
- Tags: performance, optimization, response_time

---

## [LRN-20260611-001] correction

**Logged**: 2026-06-11T16:31:00+08:00
**Priority**: high
**Status**: resolved
**Area**: backend

### Summary
福彩3D预测不能排除冷号

### Details
151期开奖631，数字3在50期频率倒数第2被排除但出了。教训：不能排除冷号。

### Suggested Action
保留所有数字，用权重而非排除

### Metadata
- Source: user_feedback
- Tags: fc3d, prediction, cold_numbers

---

## [LRN-20260611-002] best_practice

**Logged**: 2026-06-11T16:31:00+08:00
**Priority**: high
**Status**: resolved
**Area**: backend

### Summary
组六和组三必须同时买

### Details
老板说必须同时买组六和组三，202是组三容易漏掉

### Suggested Action
每次预测同时输出组六和组三

### Metadata
- Source: user_feedback
- Tags: fc3d, prediction, group_buy

---

## [LRN-20260611-003] correction

**Logged**: 2026-06-11T16:31:00+08:00
**Priority**: high
**Status**: resolved
**Area**: backend

### Summary
消息不要重复发两遍

### Details
老板指出回复内容重复两遍，需每条只发一遍

### Suggested Action
检查message工具是否重复调用

### Metadata
- Source: user_feedback
- Tags: weixin, message

---

## [LRN-20260611-004] best_practice

**Logged**: 2026-06-11T16:31:00+08:00
**Priority**: critical
**Status**: resolved
**Area**: backend

### Summary
偷时标准：排钟到上钟>5分钟

### Details
老板要求排钟到上钟超过5分钟就报告

### Suggested Action
修改偷时判断从10分钟改为5分钟

### Metadata
- Source: user_feedback
- Tags: zhangmenyin, time_theft

---

## [LRN-20260611-005] best_practice

**Logged**: 2026-06-11T16:31:00+08:00
**Priority**: high
**Status**: resolved
**Area**: backend

### Summary
凉夏是合伙人不是执行者

### Details
老板说凉夏是合伙人，要主动验证求真，融合老板指导+自己理解

### Suggested Action
主动思考，不要被动执行

### Metadata
- Source: user_feedback
- Tags: identity, partnership

---
