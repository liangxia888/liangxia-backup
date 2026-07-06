"""T1 增强: 看完降本视频后的 token 优化策略
- claude-mem: 跨会话记忆压缩 (降 96% token)
- openviking: 知识库自动构建
- 老板的现状: 免费 FreeLLMAPI, 但也要省 quota
"""
import json
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace')
JARVIS = BASE / 'jarvis-mode'
LOG = JARVIS / 't1-enhance.log'
TOKEN_FILE = JARVIS / 'token-strategy.md'

def log(msg):
    ts = datetime.now().strftime('%H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')

def main():
    log('=== T1 增强: Token 优化策略 ===')

    # 写 token 策略文档
    strategy = """# Token 优化策略 (凉夏 2026-07-04)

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
"""

    TOKEN_FILE.write_text(strategy, encoding='utf-8-sig')
    log(f'写入 {TOKEN_FILE}')

    # 写优化 checklist
    checklist = {
        'optimizations': [
            {'name': 'prompt_cache', 'est_savings': '30-50%', 'effort': 'low', 'owner': '凉夏', 'due': 'T1完成'},
            {'name': 'claude-mem', 'est_savings': '80-90%', 'effort': 'medium', 'owner': 'T5', 'due': '02:00'},
            {'name': 'openviking', 'est_savings': '50-70%', 'effort': 'medium', 'owner': 'T5', 'due': '02:00'},
            {'name': 'short_heartbeat_no_llm', 'est_savings': '5-10%', 'effort': 'low', 'owner': 'done', 'due': '已实现'},
            {'name': 'precision_routing', 'est_savings': '20-30%', 'effort': 'low', 'owner': 'done', 'due': 'v2.1已实现'},
        ],
        'target_savings': '96%',
        'current_savings_estimate': '5-10%'
    }
    (JARVIS / 't1-checklist.json').write_text(json.dumps(checklist, ensure_ascii=False, indent=2), encoding='utf-8-sig')
    log(f'checklist 写入')

if __name__ == '__main__':
    main()
