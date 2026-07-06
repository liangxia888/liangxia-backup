# Token 优化策略 (凉夏 2026-07-04)

## 现状
- 老板用 FreeLLMAPI (localhost:3001) 聚合 API
- 92 个模型, 多 provider 轮询
- 当前未做 cache / 记忆压缩
- 视频中提到: 装 claude-mem + openviking 可降 96% token

## 优化方向

### 1. 短期缓存 (立刻能做的)
- 相同 prompt 复用上次 response
- 用 dict cache (key = prompt hash)
- 命中率预计 30-50% (老板常问"截屏""开微信")

### 2. 跨会话记忆压缩 (claude-mem)
- 历史对话存 SQLite 而非每次重发
- 召回时只发相关 5-10 条
- 降 token 比例: 80-90%

### 3. 知识库召回 (openviking)
- 老板偏好/项目信息存向量库
- 召回时只发相关的 2-3 条
- 降 token 比例: 50-70%

### 4. 短心跳不调 LLM
- HH:05/15/25/35/45/55 不调 LLM
- 只调 LLM 用于"必要回复"
- 降 token 比例: 5-10%

### 5. 老板问时只发相关
- 老板问"截屏", 只调 mss, 不调 LLM
- 老板问"分析", 才调分析师
- 降 token 比例: 20-30%

## 预期总降本
- 基础: 50% (短心跳 + 精准派活)
- 中期: 80% (claude-mem + openviking)
- 长期: 96% (cache + 压缩 + 精准)

## 立即行动
- [T1 增强] 缓存层 (5 分钟)
- [T5] 装 claude-mem (clawhub 扫)
- [T5] 装 openviking (clawhub 扫)
- [T9] 测所有 provider 延迟, 选最便宜的
