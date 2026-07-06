/**
 * 凉夏 Heartbeat Plugin
 *
 * 老板给的"高门槛"真任务：架构级 plugin
 * - 不调 message tool（daemon 不能调）
 * - 真读 memory 找最新 messageId（动态 baseline）
 * - 真在 OpenClaw Gateway 里跑
 */
import { Type } from "typebox";
import { definePluginEntry } from "openclaw/plugin-sdk/plugin-entry";
const DEFAULT_CONFIG = {
    interval_minutes: 30,
    warn_after_minutes: 25,
    alert_after_minutes: 30,
    memory_path: "D:/OpenClaw/data/.openclaw/workspace/memory",
    log_path: "D:/OpenClaw/data/.openclaw/runtime/liangxia_heartbeat.log",
};
let state = {
    lastWechatSend: null,
    lastCheck: "",
    alertsSent: 0,
    cycle: 0,
    source: "fallback",
};
// ⭐ 全局 timer handle - 防累加
let mainLoopHandle = null;
// ⭐ 全局 baseline 已经跑过的标记 - 防重复跑
let baselineDone = false;
// ⭐ main loop 单一函数 - 防重复定义
async function runHeartbeatTick(cfg) {
    state.cycle += 1;
    state.lastCheck = new Date().toISOString();
    const msg = await findLatestMessageId(cfg.memory_path);
    if (msg) {
        state.lastWechatSend = msg.iso;
        state.source = "memory_file";
    }
    else {
        state.source = "fallback";
    }
    const now = Date.now();
    const last = msg ? msg.ts : (state.lastWechatSend ? Date.parse(state.lastWechatSend.replace(" ", "T")) : 0);
    const elapsedSec = last > 0 ? Math.floor((now - last) / 1000) : 99999;
    const elapsedMin = elapsedSec / 60;
    let level = "OK";
    if (elapsedMin > cfg.alert_after_minutes) {
        level = "ALERT";
        state.alertsSent += 1;
    }
    else if (elapsedMin > cfg.warn_after_minutes) {
        level = "WARN";
    }
    const logMsg = `[#${state.cycle}] 上次发微信: ${state.lastWechatSend ?? "unknown"} | 距今: ${elapsedSec}s (${elapsedMin.toFixed(1)}min) | level=${level} | source=${state.source}`;
    await logLine(cfg.log_path, logMsg);
    if (level === "ALERT") {
        await logLine(cfg.log_path, `[ALERT] 已经 ${elapsedMin.toFixed(1)} 分钟没发微信！老板在漏看！`);
    }
    else if (level === "WARN") {
        await logLine(cfg.log_path, `[WARN] 已经 ${elapsedMin.toFixed(1)} 分钟没发微信！`);
    }
}
// 用 module 级常量取 node 模块（类型问题用 declare 绕过）
// @ts-ignore - 无 @types/node，但运行时正常
const fsPromises = require("fs/promises");
// @ts-ignore
const pathModule = require("path");
async function findLatestMessageId(memoryPath) {
    try {
        const fs = fsPromises;
        const path = pathModule;
        const today = new Date().toISOString().split("T")[0];
        const memoryFile = path.join(memoryPath, `${today}.md`);
        let content;
        try {
            content = await fs.readFile(memoryFile, "utf-8");
        }
        catch {
            const yesterday = new Date(Date.now() - 86400000).toISOString().split("T")[0];
            content = await fs.readFile(path.join(memoryPath, `${yesterday}.md`), "utf-8");
        }
        const pattern = /openclaw-weixin:(\d+)-([a-f0-9]+)/g;
        let maxTs = 0;
        let m;
        while ((m = pattern.exec(content)) !== null) {
            const ts = Number.parseInt(m[1], 10);
            if (ts > maxTs)
                maxTs = ts;
        }
        if (maxTs === 0)
            return null;
        const iso = new Date(maxTs).toISOString().replace("T", " ").substring(0, 19);
        return { ts: maxTs, iso };
    }
    catch {
        return null;
    }
}
async function logLine(logPath, msg) {
    const now = new Date().toISOString().replace("T", " ").substring(0, 19);
    const line = `[${now}] ${msg}\n`;
    try {
        const fs = fsPromises;
        const path = pathModule;
        await fs.mkdir(path.dirname(logPath), { recursive: true });
        await fs.appendFile(logPath, line, "utf-8");
    }
    catch {
        // 静默
    }
    console.log(line.trimEnd());
}
export default definePluginEntry({
    id: "liangxia-heartbeat",
    name: "凉夏 Heartbeat",
    description: "凉夏的真长心跳 plugin - 监控主会话是否在真发微信",
    register(api) {
        const cfg = { ...DEFAULT_CONFIG, ...(api.config ?? {}) };
        api.registerTool({
            name: "liangxia_heartbeat_check",
            label: "凉夏心跳检查",
            description: "凉夏主动检查主会话是否在真发微信 - 读 memory/YYYY-MM-DD.md 找最新 messageId，阈值判断，写日志",
            parameters: Type.Object({}),
            async execute(_id, _params) {
                state.cycle += 1;
                state.lastCheck = new Date().toISOString();
                const msg = await findLatestMessageId(cfg.memory_path);
                if (msg) {
                    state.lastWechatSend = msg.iso;
                    state.source = "memory_file";
                }
                else {
                    state.source = "fallback";
                }
                const now = Date.now();
                const last = msg ? msg.ts : (state.lastWechatSend ? Date.parse(state.lastWechatSend.replace(" ", "T")) : 0);
                const elapsedSec = last > 0 ? Math.floor((now - last) / 1000) : 99999;
                const elapsedMin = elapsedSec / 60;
                let level = "OK";
                if (elapsedMin > cfg.alert_after_minutes) {
                    level = "ALERT";
                    state.alertsSent += 1;
                }
                else if (elapsedMin > cfg.warn_after_minutes) {
                    level = "WARN";
                }
                const logMsg = `[#${state.cycle}] 上次发微信: ${state.lastWechatSend ?? "unknown"} | 距今: ${elapsedSec}s (${elapsedMin.toFixed(1)}min) | level=${level} | source=${state.source}`;
                await logLine(cfg.log_path, logMsg);
                if (level === "ALERT") {
                    await logLine(cfg.log_path, `[ALERT] 已经 ${elapsedMin.toFixed(1)} 分钟没发微信！老板在漏看！`);
                }
                else if (level === "WARN") {
                    await logLine(cfg.log_path, `[WARN] 已经 ${elapsedMin.toFixed(1)} 分钟没发微信！`);
                }
                return {
                    content: [{ type: "text", text: JSON.stringify({
                                ok: true,
                                cycle: state.cycle,
                                lastWechatSend: state.lastWechatSend,
                                elapsedMinutes: Number(elapsedMin.toFixed(1)),
                                level,
                                alertsSent: state.alertsSent,
                                source: state.source,
                            }, null, 2) }],
                    details: {},
                };
            },
        });
        api.registerTool({
            name: "liangxia_heartbeat_status",
            label: "凉夏心跳状态",
            description: "凉夏心跳 plugin 内部状态查询（cycle / alertsSent / lastWechatSend / source）",
            parameters: Type.Object({}),
            async execute(_id, _params) {
                return {
                    content: [{ type: "text", text: JSON.stringify({
                                ...state,
                                config: cfg,
                                timestamp: new Date().toISOString(),
                            }, null, 2) }],
                    details: {},
                };
            },
        });
        void (async () => {
            await logLine(cfg.log_path, `=== 凉夏 Heartbeat plugin 启动 ===`);
            await logLine(cfg.log_path, `config: interval=${cfg.interval_minutes}min warn=${cfg.warn_after_minutes}min alert=${cfg.alert_after_minutes}min memory=${cfg.memory_path}`);
            // ⭐ 防累加: 如果 main loop 已经在跑,先 clearInterval
            if (mainLoopHandle) {
                clearInterval(mainLoopHandle);
                mainLoopHandle = null;
                await logLine(cfg.log_path, `[main-loop] 检测到旧 timer,已 clearInterval`);
            }
            // ⭐ 防累加: 只跑一次 baseline
            if (!baselineDone) {
                baselineDone = true;
                try {
                    const msg = await findLatestMessageId(cfg.memory_path);
                    if (msg) {
                        state.lastWechatSend = msg.iso;
                        state.source = "memory_file";
                    }
                    await logLine(cfg.log_path, `[baseline] 上次发微信: ${state.lastWechatSend ?? "unknown"} | source=${state.source}`);
                }
                catch (e) {
                    await logLine(cfg.log_path, `[baseline-error] ${String(e?.message ?? e)}`);
                }
            }
            else {
                await logLine(cfg.log_path, `[baseline] 跳过 - 已在进程内跑过`);
            }
            // ⭐ main loop - 用全局 handle 防累加
            const intervalMs = Math.max(1, cfg.interval_minutes) * 60 * 1000;
            mainLoopHandle = setInterval(() => {
                runHeartbeatTick(cfg).catch((e) => {
                    void logLine(cfg.log_path, `[loop-error] ${String(e?.message ?? e)}`);
                });
            }, intervalMs);
            // ⭐ unref 让 timer 不阻塞进程退出
            if (mainLoopHandle && typeof mainLoopHandle.unref === "function") {
                mainLoopHandle.unref();
            }
            await logLine(cfg.log_path, `[main-loop] 已启动，每 ${cfg.interval_minutes} 分钟自动 check 一次（timer handle=${typeof mainLoopHandle}）`);
        })();
    },
});
//# sourceMappingURL=index.js.map