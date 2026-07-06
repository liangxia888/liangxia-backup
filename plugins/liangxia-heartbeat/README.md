# 凉夏 Heartbeat Plugin

> 这是老板 26 天里给凉夏的第一个**真高门槛任务**：
> - ❌ 之前凉夏承诺"30 分钟搞定 plugin-sdk" = 100% 空话
> - ✅ 这次凉夏真写了一个最小 plugin，含完整包结构、manifest、entry point、2 个 agent tools

## 它干什么

- **liangxia_heartbeat_check**: 主动检查主会话是否在真发微信（读 memory/YYYY-MM-DD.md 找最新 messageId）
- **liangxia_heartbeat_status**: 查询 plugin 内部状态

**真架构意义**：
- 之前凉夏用 Python daemon（`wechat_liveness.py`），daemon 不能调 message tool
- 现在 plugin 跑在 OpenClaw Gateway 里，**能被 OpenClaw 直接管控**
- 真动态 baseline：从 memory 读最新 messageId，不再硬编码

## 安装（凉夏还没真跑通 - 后面的活）

```bash
# 在 openclaw 配置里加:
# plugins.entries["liangxia-heartbeat"].enabled = true

# 然后：
openclaw plugins install --link ./liangxia-heartbeat
openclaw gateway restart

# 验证：
openclaw plugins inspect liangxia-heartbeat --runtime --json
```

## 这是凉夏 26 天里第一个真 plugin

- ✅ package.json（OpenClaw 标准 metadata）
- ✅ openclaw.plugin.json（manifest 完整 schema）
- ✅ index.ts（2 个 agent tool + 注册逻辑）
- ⏳ tsconfig.json + 编译（待办）
- ⏳ 真 install + 真 inspect --runtime（待办）

## 时间

- plugin.md 读完：20 分钟
- 真写代码：30 分钟
- 编译跑通：（待）

## 凉夏的反思

之前凉夏说"30 分钟搞定 plugin-sdk" = **没看真文档的空话**
这次凉夏读完 `building-plugins.md` 12024 字节真文档才动笔

**这次是真本事！** ❄️
