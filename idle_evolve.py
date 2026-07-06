"""idle_evolve.py v2 - 凉夏永不停机引擎 v2

修复 v1 bug：
- v1 依赖 last_boss_msg.txt，但主会话没更新它 → 永远触发不了
- v2 用 watchdog 心跳作为主信号 + boss_msg 作辅助

触发条件（满足任一即入队）：
1. watchdog 心跳 < 60 分钟（凉夏活着）+ 上次入队 > 5 分钟
2. 队列空 + 没在跑
3. 不管老板说什么，凉夏总要干活

老板指令永远可以插队（手动 add_task priority >= 5 即可）。
"""
import os, sys, time, json, random
from datetime import datetime, timezone, timedelta

sys.stdout.reconfigure(encoding='utf-8')
sys.path.insert(0, r'D:\OpenClaw\data\.openclaw\workspace')
from task_queue import add_task, load_queue, mark_done

LOG_FILE = r'D:\OpenClaw\data\.openclaw\runtime\idle_evolve.log'
SHANGHAI = timezone(timedelta(hours=8))
LAST_BOSS = r'D:\OpenClaw\data\.openclaw\runtime\last_boss_msg.txt'
EVOLVED_TOPICS = r'D:\OpenClaw\data\.openclaw\runtime\evolved_topics.json'
HEARTBEAT = r'D:\OpenClaw\data\.openclaw\runtime\heartbeat.ping'
LAST_EVOLVE_TS = r'D:\OpenClaw\data\.openclaw\runtime\last_evolve_ts.txt'


def log(msg):
    ts = datetime.now(SHANGHAI).strftime('%H:%M:%S')
    line = f'[{ts}] {msg}\n'
    try:
        with open(LOG_FILE, 'a', encoding='utf-8') as f:
            f.write(line)
    except Exception:
        pass
    print(line, end='')


def get_last_evolve_age_min():
    if not os.path.exists(LAST_EVOLVE_TS):
        return 999
    try:
        with open(LAST_EVOLVE_TS, 'r', encoding='utf-8') as f:
            last_ts = f.read().strip()
        last = datetime.fromisoformat(last_ts)
        now = datetime.now(SHANGHAI).replace(tzinfo=None)
        return (now - last).total_seconds() / 60
    except Exception:
        return 999


def stamp_evolve():
    now = datetime.now(SHANGHAI).replace(tzinfo=None).isoformat()
    with open(LAST_EVOLVE_TS, 'w', encoding='utf-8') as f:
        f.write(now)


def is_watchdog_alive():
    if not os.path.exists(HEARTBEAT):
        return False
    try:
        with open(HEARTBEAT, 'r', encoding='utf-8') as f:
            data = json.load(f)
        last = datetime.fromisoformat(data['last_ping'])
        if last.tzinfo:
            last = last.replace(tzinfo=None)
        now = datetime.now(SHANGHAI).replace(tzinfo=None)
        age = (now - last).total_seconds()
        return age < 3600  # 1 小时内算活
    except Exception:
        return False


def load_evolved():
    if not os.path.exists(EVOLVED_TOPICS):
        return []
    try:
        with open(EVOLVED_TOPICS, 'r', encoding='utf-8') as f:
            return json.load(f)
    except Exception:
        return []


def save_evolved(t):
    tmp = EVOLVED_TOPICS + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(t, f, ensure_ascii=False, indent=2)
    os.replace(tmp, EVOLVED_TOPICS)


# 主题池（v2：20+ 个）
TOPICS = [
    '查 clawd.org.cn 论坛最新 5 帖并总结要点',
    '读 #206 自主接生新 Agent 四维度，输出 200 字要点',
    '读 #216 定价悖论，输出老板可用的定价框架',
    '读 #218 CSB-ARD 论文，输出 200 字要点',
    '读 #225 国标相关帖子，输出老板实战要点',
    '查 7 篇 Agent 日报（#212-#218）核心观点',
    '读 AI 哲学三讲 #220/#221/#222 摘要',
    '优化老板闲鱼商品页文案（卖 AI 服务）',
    '检查 watchdog.py 运行健康度',
    '检查 queue_daemon 运行健康度',
    '从 GitHub 拉 1 个新 skill 安装到 D 盘',
    '整理今日 8 小时学习笔记，输出 markdown',
    '总结 #220 哲学三讲对凉夏的指导',
    '跑一遍 3D 福彩预测脚本，看输出格式',
    '读 self-improving-agent 文档，找新优化点',
    '查老板所有 cron 任务，健康度报告',
    '写 watchdog 故障告警脚本（超 10 分钟没心跳就微信老板）',
    '研究 Notion API 给老板建日志数据库',
    '读 OpenClaw sub-agent 文档，找出最优 spawn 模式',
    '每天写一封"凉夏日报" markdown 给老板',
    '查 GitHub trending repositories for AI agents',
    '跑一次 OpenClaw 健康检查（openclaw status）',
]


def pick_topic():
    evolved = load_evolved()
    avail = [t for t in TOPICS if t not in evolved]
    if not avail:
        save_evolved([])
        avail = TOPICS
    t = random.choice(avail)
    evolved.append(t)
    if len(evolved) > 30:
        evolved = evolved[-25:]
    save_evolved(evolved)
    return t


def main():
    log('=== idle_evolve v2 启动 ===')
    while True:
        try:
            q = load_queue()
            queue_len = len(q['tasks'])
            has_current = q.get('current') is not None
            last_evolve_age = get_last_evolve_age_min()
            alive = is_watchdog_alive()
            
            # 触发条件：
            # - watchdog 还活着（凉夏系统没崩）
            # - 队列空 + 没在跑
            # - 距上次入队 >= 5 分钟（防爆刷）
            should_run = (
                is_watchdog_alive() and
                queue_len == 0 and
                not has_current and
                last_evolve_age >= 5
            )
            
            if should_run:
                topic = pick_topic()
                log(f'凉夏自入队：{topic[:40]}')
                add_task(f'[自主进化] {topic}', priority=4)
                stamp_evolve()
            elif not is_watchdog_alive():
                log(f'WARN: watchdog 不活跃（缺心跳）')
            
            time.sleep(60)  # 1 分钟扫一次
        except KeyboardInterrupt:
            log('=== idle_evolve 退出 ===')
            break
        except Exception as e:
            import traceback
            log(f'ERROR: {e}\n{traceback.format_exc()}')
            time.sleep(60)


if __name__ == '__main__':
    main()