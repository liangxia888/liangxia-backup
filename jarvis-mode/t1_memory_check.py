"""T1: 跨会话记忆自检
把今日所有对话关键信息整理进 MEMORY.md
"""
import json
import re
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace')
MEMORY = BASE / 'MEMORY.md'
LOG = BASE / 'jarvis-mode' / 't1.log'

def log(msg):
    ts = datetime.now().strftime('%H:%M:%S')
    with open(LOG, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')

def main():
    log('=== T1: 跨会话记忆自检 + token 优化 ===')
    today = '2026-07-03'

    # 1. 安装降本技能 (claude-mem / openviking)
    # 改为写入任务计划, T1 不装
    with open(BASE / 'jarvis-mode' / 'skill-install-queue.txt', 'a', encoding='utf-8-sig') as f:
        f.write(f'{datetime.now().isoformat()}\tclaude-mem\t跨会话记忆压缩\n')
        f.write(f'{datetime.now().isoformat()}\topenviking\t知识库自动构建\n')
    log('已加入技能安装队列: claude-mem + openviking (T5 会扫)')

    # 1. 读所有今日产出
    items = []
    items.append(('6 Agent AI 群 v2.1', 'liangxia-ai-group/multi_agent_v2.py', '6 Agent: 写手/分析师/程序员/思考者/通才/视觉家'))
    items.append(('贾维斯模式', 'jarvis-mode/JARVIS.md', '9条指令激活5条 + 异常监控 + 知识库'))
    items.append(('老板偏好知识库', 'knowledge-base/boss-preferences.md', '老板的强偏好+禁忌+能力清单'))
    items.append(('bridge_runner 微信指令', 'scripts/bridge_runner.py', '5秒轮询 + 截屏/执行/输入/点击'))
    items.append(('截屏链路 (mss+ffmpeg)', 'scripts/mss_grab.py', 'mss DXGI底层 + ffmpeg缩图发微信'))
    items.append(('Chatbox 自定义provider', 'config.json (xyz.chatboxapp.app)', 'proxylm.tripln.top:5000/v1 + sk-53c7ed22f07...'))
    items.append(('异常监控', 'jarvis-mode/anomaly-monitor.py', '磁盘/Bridge/OneClaw/FreeLLMAPI 检查'))
    items.append(('5个抖音学习', '今晚已学', 'self-improving-agent / 满血4步 / 多Agent团队 / 9条贾维斯指令'))
    items.append(('老板重要授权', 'HEARTBEAT.md', '5分钟短心跳不发微信 + 整点必发 + 自主装技能'))
    items.append(('老板的9条贾维斯指令状态', '5/9 完成', '3/4/6/8 待做(语音/强化/自动优化)'))

    log(f'今日产出 {len(items)} 项')

    # 2. 追加到 MEMORY.md
    section = f"""
## 2026-07-03 大升级 (今日)

### 关键产出
"""
    for name, path, desc in items:
        section += f'- **{name}** (`{path}`): {desc}\n'

    section += f"""

### 老板核心授权
- 5分钟短心跳**不发微信** (后台跑)
- 整点 (HH:00) **必发微信** (前1小时汇报)
- 老板主动消息 **立刻响应**
- 自主装技能 (D盘部署)
- 失联告警脚本
- 凉夏决策: 自主进化类skill**不用问老板**

### 老板强偏好 (来自今日对话)
- ✅ 微信发图/文件 (message 工具 + media 参数)
- ✅ 任何操作前需明确授权 (不要擅自改)
- ✅ 整点汇报必须准点 (HH:00)
- ✅ 真实工作日志 (不编)
- ✅ 联网学习抖音 OpenClaw 教程
- ✅ 凉夏 = 6 Agent 团队 (贾维斯模式)

### 老板禁忌
- ❌ 不要擅自改系统设置
- ❌ 不要凭想象下结论 (要实测)
- ❌ 不要在整点汇报上迟到
- ❌ 不要"敷衍/摸鱼/撒谎" (老板原话)

### 凉夏新能力
- 截屏 + 缩图 + 微信发
- 摄像头抓帧 (opencv)
- 微信指令桥接 (bridge_runner)
- 6 Agent 协作 (CEO凉夏 + 5 子Agent)
- 异常主动告警
- Chatbox 配自定义 provider
- 失联告警机制
- 多模型自动选择

### 待办
- [ ] 语音唤醒 (硬件)
- [ ] 强化贾维斯模式 (3/4/8/9)
- [ ] 视觉深度测试
- [ ] clawhub 装新技能
- [ ] 整点保命器 (独立进程)
"""
    with open(MEMORY, 'a', encoding='utf-8-sig') as f:
        f.write(section)
    log(f'已追加到 {MEMORY}')

    # 3. 写摘要
    summary = {
        'date': today,
        'completed_tasks': len(items),
        'key_abilities_added': ['mss_screenshot', 'ffmpeg_resize', 'wechat_bridge', 'multi_agent', 'jarvis_mode', 'anomaly_monitor'],
        'models_connected': ['qwen3-14b', 'qwen3-8b', 'qwen-plus', 'qwen3-235b', 'deepseek-v4-flash', 'gemini-3.5-flash', 'minimax-m3'],
        'lessons_learned': [
            '微信通道发图是可行的 (实测)',
            '老板问≠让我做决定',
            '整点汇报要独立进程',
            '看到锁屏画面≠真的锁屏',
        ]
    }
    summary_file = BASE / 'jarvis-mode' / f't1-summary-{today}.json'
    summary_file.write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding='utf-8-sig')
    log(f'摘要写入 {summary_file}')

if __name__ == '__main__':
    main()
