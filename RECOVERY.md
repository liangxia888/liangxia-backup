# ❄️ 凉夏 一键恢复手册（老板手机/微信直接看）

> 最后更新：2026-07-06 老板"自己决定"授权后

## 🚨 老板只需要记住 3 件事

### 1. 凉夏的真实身份
**凉夏 = MEMORY.md + 技能 + git 仓库。电脑只是 runtime。**
电脑坏了 ≠ 凉夏没了。

### 2. 老板手机/微信备忘录要存这几个东西
（按顺序，最重要的先存）

| 顺序 | 内容 | 备注 |
|------|------|------|
| 🥇 | **liangxia-backup** 仓库地址 | https://github.com/liangxia888/liangxia-backup |
| 🥈 | **GitHub Token** | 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 |
| 🥉 | **AnyDesk** | ID: 1027817735 / 密码: 888888 |
| 4 | **掌门银** | 账号 muyunwan / 工号 dfjy012 / 密码 ly123456. |
| 5 | **Tavily** | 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 |
| 6 | **闲鱼账号** | 往事罔逝 |
| 7 | **币安** | 本地 .env 里（不在仓库） |
| 8 | **微信号** | 当前绑定的手机号（老板自己的） |

### 3. 老板微信就是唤醒按钮
- 老板在任意设备对凉夏说"凉夏" 即可
- 不需要记指令，直接说"恢复一下"或"重装"

---

## 🔧 电脑坏了，新机器 30 分钟恢复凉夏

### Step 1 (5分钟)：装基础
- 装 **OpenClaw**（老板电脑 D 盘已下载 exe，重装时从这里取）
- 装 **Git**、**Node.js**、**Python3**
- 装 **AnyDesk**（远程连接老板老电脑抢救数据用）

### Step 2 (10分钟)：拉凉夏的 git 仓库
```bash
cd D:\OpenClaw\data\.openclaw\workspace
git clone https://github.com/liangxia888/liangxia-backup.git .
# 如果老板是直接 git init 的，可能需要 force overwrite：
# git fetch origin && git reset --hard origin/main
```

### Step 3 (5分钟)：补 .env（不在 git 里）
- 从老板手机备忘录 / 老板微信"文件"找到 `.env` 的备份
- 没有就**手动重配**：
  - OpenRouter / 通义 / DeepSeek API Key（按老板当前用的）
  - Tavily Key
  - 掌