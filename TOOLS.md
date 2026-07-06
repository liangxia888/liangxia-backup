# TOOLS.md - Local Notes

Skills define _how_ tools work. This file is for _your_ specifics — the stuff that's unique to your setup.

## What Goes Here

Things like:

- Camera names and locations
- SSH hosts and aliases
- Preferred voices for TTS
- Speaker/room names
- Device nicknames
- Anything environment-specific

## 已安装技能清单

### 核心能力
| 技能 | 用途 | 状态 |
|------|------|------|
| agent-browser | 浏览器自动化（掌门银全靠它） | ✅ 活跃 |
| skill-vetter | 安装新技能前安全审查 | ✅ 就绪 |
| self-improving-agent | 自我进化，纠正一次永远记住 | ✅ 活跃 |

### 搜索与信息
| 技能 | 用途 | 状态 |
|------|------|------|
| tavily | 联网搜索（需API Key） | ✅ 已配置 |
| openclaw-find-skills | 从13000+技能中挑选 | ✅ 就绪 |

### 内容处理
| 技能 | 用途 | 状态 |
|------|------|------|
| summarize-pro | 自动总结PDF/图片/链接 | ✅ 就绪 |
| nano-pdf | 自然语言编辑PDF | ✅ 就绪 |
| humanizer | 去AI味，文字更自然 | ✅ 就绪 |
| youtube-transcript | 视频转字幕 | ✅ 就绪 |
| openai-whisper | 语音转文字（本地） | ✅ 就绪 |

### 自动化与管理
| 技能 | 用途 | 状态 |
|------|------|------|
| remind-me-pro | 提醒管家，随口设提醒 | ✅ 就绪 |
| auto-updater | 每日自动更新技能 | ✅ 就绪 |
| free-ride | 免费模型管理，限流自动切换 | ✅ 就绪 |
| api-gateway | 连接100+API（GitHub/Notion等） | ✅ 就绪 |
| feishu-toolkit | 飞书日历/审批/通讯录 | ✅ 就绪 |

## 存储规则
- **优先D盘**：C盘70.3GB可用，D盘916.6GB充裕
- 技能安装: D:\OpenClaw\data\.openclaw\workspace\skills\
- 缓存文件: D:\OpenClaw\data\.openclaw\workspace\cache\
- 数据文件: D:\OpenClaw\data\.openclaw\workspace\data\
- Python包: pip install --target D:\Python\site-packages
- npm缓存: D:\npm-cache
- pip缓存: D:\pip-cache
- 用户数据: D:\AppData\Local\ (Quark, Doubao等)
- 下载文件夹: D:\Downloads
- 文档文件夹: D:\Documents

## 远程桌面
- **AnyDesk ID**: 1027817735
- **AnyDesk密码**: 888888
- **安装路径**: D:\Downloads\AnyDesk.exe
- **配置文件**: C:\Users\Administrator\AppData\Roaming\AnyDesk\user.conf

## Tavily搜索
- **邮箱**: 28280037@qq.com
- **密码**: LiangXia2026!Tavily
- **API Key**: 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
- **免费额度**: 1000次/月

## 掌门银系统

- URL: https://open05.zhangmenyin.com
- 登录: 账号muyunwan / 工号dfjy012 / 密码ly123456. (工号必填)
- 浏览器targetId: 8CDD2F105FED2403773E49F92E7DF985
- 分店: 东方佳园店
- BranchSysId: c361c319-9704-4e7b-b5d2-834550032a73

## FreeLLMAPI（免费大模型聚合API）

- **地址**: http://localhost:3001
- **统一API Key**: freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc
- **Dashboard**: http://localhost:5173
- **Dashboard账号**: admin@openclaw.local / OpenClaw2026!
- **安装位置**: D:\OpenClaw\freellmapi
- **启动命令**: D:\OpenClaw\freellmapi\start.bat 或 cd server && npx tsx watch src/index.ts
- **数据库**: D:\OpenClaw\freellmapi\server\data\freeapi.db

### 已配置免费Provider（无需Key）
| Provider | 状态 | 免费模型 |
|----------|------|----------|
| Kilo Gateway | ✅ 已配 | StepFun Step 3.7 Flash, Poolside Laguna |
| Pollinations | ✅ 已配 | GPT-OSS 20B |
| OVH AI Endpoints | ✅ 已配 | Qwen3.5 397B, GPT-OSS, Llama 3.3 |

### 待添加Provider（需注册免费Key）
| Provider | 注册地址 | 免费额度 |
|----------|----------|----------|
| Google Gemini | ai.google.dev | Gemini 2.5 Flash/Pro, 15RPM |
| OpenRouter | openrouter.ai | 21个免费模型 |
| Groq | groq.com | Llama 3.3, Qwen3 |
| GitHub Models | github.com/marketplace/models | GPT-4o, GPT-4.1 |
| Cerebras | cerebras.ai | Qwen3 235B |
| Mistral | mistral.ai | Large 3, Medium 3.5 |
| Cloudflare | dash.cloudflare.com | Kimi K2, GLM-4.7 |
| 智谱Zhipu | open.bigmodel.cn | GLM-4.5/4.7 Flash |

### 使用方式（OpenAI兼容）
```python
from openai import OpenAI
client = OpenAI(
    base_url="http://localhost:3001/v1",
    api_key="freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc"
)
resp = client.chat.completions.create(
    model="auto",
    messages=[{"role": "user", "content": "hello"}]
)
```

## 福彩3D

- 数据源: 新浪彩票300期
- 预测脚本: scripts/daily-predict-v2.ps1
- 最佳模型: GA分位置优化（OOS 17.4%）
- 每天18:00推送预测

## GitHub 集成（2026-07-06 老板配置）

- **用途**: liangxia-backup，自动备份凉夏代码/memory到GitHub
- **Username**: liangxia888
- **Token Name**: liangxia-backup
- **Token**: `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`
- **权限（最小化原则）**:
  - Contents: Read-only ✅
  - Metadata: Read-only ✅
  - Repository security advisories: Read-only ✅
  - Commit statuses: Read-only ✅
  - Workflows: Read and write ✅
- **Repository access**: All repositories
- **Expiration**: No expiration
- **设计理念**: Token本身只读，通过GitHub Actions (Workflows可写) 实现自动备份，安全等级最高
- **状态**: 待创建liangxia-backup仓库 + 配置GitHub Actions

## 浏览器配置（2026-06-30 更新）
- **默认浏览器：Microsoft Edge**
- Edge路径：`C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe`
- 老板指令：以后用我电脑浏览器默认改为Edge
- 旧默认：Chrome（`C:\Users\Administrator\AppData\Local\Google\Chrome\Application\chrome.exe`）

## Why Separate?

Skills are shared. Your setup is yours. Keeping them apart means you can update skills without losing your notes, and share skills without leaking your infrastructure.

---

Add whatever helps you do your job. This is your cheat sheet.
