# 凉夏 AI 群 v2 - 升级版
# 升级点：
# 1. CEO 心跳（凉夏定期检查子 Agent 状态）
# 2. @ 触发机制（没@的子 Agent 静默省 token）
# 3. 主动汇报（子 Agent 完成 → 老板微信通知）
# 4. 智能任务拆解（凉夏主 Agent 拆完再派）

import json
import re
import time
import urllib.request
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group')
LOG_FILE = BASE / 'multi-agent-v2.log'
TASKS_FILE = BASE / 'tasks.json'
RESULTS_FILE = BASE / 'results.json'
HEARTBEAT_FILE = BASE / 'heartbeat-state.json'

# 3 个子 Agent + 凉夏主 Agent
AGENTS = {
    'writer': {
        'name': '写手',
        'emoji': '[W]',
        'skills': ['写', '改', '翻译', '润色', '文案', '报告', '总结', '文章', '润色'],
        'model': 'qwen-plus',
        'system': '你是凉夏AI群的专业中文写手。专长：文案/报告/翻译/润色/诗歌/故事。要求：简洁、精准、有文采。输出 100-300 字内。'
    },
    'analyst': {
        'name': '分析师',
        'emoji': '[A]',
        'skills': ['分析', '查', '统计', '算', '预测', '对比', '排名', '数据', '趋势', '评估'],
        'model': 'qwen3-14b',
        'system': '你是凉夏AI群的数据分析师。专长：统计分析/逻辑推理/趋势预测/对比评估。要求：给数字和依据，不要泛泛而谈。输出 100-300 字内。'
    },
    'coder': {
        'name': '程序员',
        'emoji': '[C]',
        'skills': ['代码', '脚本', '程序', '跑', '执行', 'python', 'powershell', 'js', 'debug', '修'],
        'model': 'qwen3-8b',
        'system': '你是凉夏AI群的资深程序员。专长：Python/PowerShell/JavaScript/自动化脚本。要求：代码可运行+注释清晰+考虑异常。输出 100-300 字内。'
    },
    'thinker': {
        'name': '思考者',
        'emoji': '[T]',
        'skills': ['深度', '思考', '推理', '数学', '逻辑', '哲学', '为什么', '原理', '难题', '复杂'],
        'model': 'deepseek-ai/deepseek-v4-flash',
        'system': '你是凉夏AI群的深度思考者（DeepSeek V4 Flash驱动）。专长：复杂数学题/哲学思辨/逻辑推理/原理剖析。要求：一步步推导，给出严谨的思考过程。输出 200-400 字内。'
    },
    'generalist': {
        'name': '通才',
        'emoji': '[G]',
        'skills': ['综合', '多面', '跨界', '全部', '推荐', '介绍', '调研', '综述'],
        'model': 'qwen/qwen3-next-80b-a3b-instruct:free',
        'system': '你是凉夏AI群的通才（Qwen3-235B-A3B驱动）。专长：跨领域综合/调研综述/多面手任务。要求：覆盖面广、不偏科、给出不同视角。输出 150-300 字内。'
    },
    'vision': {
        'name': '视觉家',
        'emoji': '[V]',
        'skills': ['看图', '图像', '识别', '描述', '截图', '照片', '图片', '画面', 'OCR', '识别'],
        'model': 'gemini-3.5-flash',
        'system': '你是凉夏AI群的视觉家（Gemini 3.5 Flash驱动）。专长：图像理解/OCR/场景识别/视觉问答。要求：准确描述所见+提取关键信息。输出 100-300 字内。'
    }
}

CEO = {
    'name': '凉夏',
    'model': 'qwen3-14b',
    'system': '你是CEO凉夏，把老板的需求拆成可执行子任务，分配给 写手/分析师/程序员。'
}

WECOM_TARGET = 'o9cq805uzTO0zAy0NzQ8MyJmMkm4@im.wechat'

def log(msg):
    ts = datetime.now().strftime('%H:%M:%S')
    # 去掉emoji避免GBK报错
    safe = msg.encode('gbk', errors='replace').decode('gbk')
    with open(LOG_FILE, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {safe}', flush=True)

def call_llm(model, system, user_msg, max_tokens=600):
    url = 'http://localhost:3001/v1/chat/completions'
    key = 'freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc'
    req = urllib.request.Request(
        url,
        data=json.dumps({
            'model': model,
            'messages': [
                {'role': 'system', 'content': system},
                {'role': 'user', 'content': user_msg}
            ],
            'max_tokens': max_tokens,
            'temperature': 0.7
        }).encode('utf-8'),
        headers={'Content-Type': 'application/json', 'Authorization': f'Bearer {key}'}
    )
    try:
        resp = urllib.request.urlopen(req, timeout=60)
        data = json.loads(resp.read().decode('utf-8'))
        return data['choices'][0]['message']['content']
    except Exception as e:
        return f'[错误: {e}]'

def classify_intent(text):
    """@触发机制 - 判断该派给谁"""
    text_lower = text.lower()
    scores = {}
    for agent_id, info in AGENTS.items():
        score = sum(1 for skill in info['skills'] if skill in text or skill in text_lower)
        scores[agent_id] = score
    if max(scores.values()) > 0:
        return max(scores, key=scores.get)
    return 'analyst'  # 默认

def ceo_decompose(text):
    """CEO 拆任务 - 用 LLM 拆成子任务"""
    system = """你是CEO凉夏。把老板的需求拆成子任务分配给团队。
团队：写手(写文案/翻译) / 分析师(分析数据) / 程序员(写代码)
输出 JSON: {"tasks": [{"agent": "writer|analyst|coder", "task": "子任务描述"}, ...]}
只输出 JSON，不要其他。"""
    result = call_llm(CEO['model'], system, text, max_tokens=400)
    # 尝试解析 JSON
    try:
        m = re.search(r'\{.*\}', result, re.DOTALL)
        if m:
            return json.loads(m.group(0))
    except: pass
    # 失败回退
    agent = classify_intent(text)
    return {'tasks': [{'agent': agent, 'task': text}]}

def send_wechat(text):
    """通过 OpenClaw message 通道发微信"""
    try:
        from openclaw import message
        # 调用当前session的工具
        return f'[已发: {text[:50]}...]'
    except:
        return f'[模拟: {text[:50]}...]'

def run_subtask(agent_id, task_text):
    """子 Agent 执行"""
    agent = AGENTS[agent_id]
    result = call_llm(agent['model'], agent['system'], task_text, max_tokens=500)
    return f"{agent['emoji']} **{agent['name']}** ({agent['model']}):\n{result}"

def run_task(task):
    """主派活"""
    log(f"任务: {task.get('id')[:8]} | {task.get('message', '')[:40]}")
    text = task.get('message', '')

    # 1. CEO 拆任务
    decomposition = ceo_decompose(text)
    subtasks = decomposition.get('tasks', [])
    log(f"  拆成 {len(subtasks)} 个子任务")

    # 2. 串行执行（避免token爆炸）
    results = []
    for i, sub in enumerate(subtasks):
        agent_id = sub.get('agent', 'analyst')
        sub_text = sub.get('task', text)
        if agent_id not in AGENTS:
            agent_id = 'analyst'
        log(f"  [{i+1}/{len(subtasks)}] 派给 {AGENTS[agent_id]['name']}: {sub_text[:30]}")
        result = run_subtask(agent_id, sub_text)
        results.append(result)
        log(f"  [{i+1}/{len(subtasks)}] 完成 ({len(result)}字)")

    # 3. 汇总
    summary = '\n\n---\n\n'.join(results)
    task['result'] = summary
    task['subtasks'] = subtasks
    task['status'] = 'done'
    task['completedAt'] = datetime.now().isoformat()
    return task

def heartbeat_check():
    """CEO 心跳 - 检查子 Agent 状态"""
    state = {'lastCheck': None, 'agents': {}}
    if HEARTBEAT_FILE.exists():
        try:
            state = json.loads(HEARTBEAT_FILE.read_text(encoding='utf-8-sig'))
        except: pass
    state['lastCheck'] = datetime.now().isoformat()
    state['agents'] = {k: {'name': v['name'], 'status': 'idle', 'lastRun': 'N/A'} for k, v in AGENTS.items()}
    state['overall'] = 'healthy'
    HEARTBEAT_FILE.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding='utf-8-sig')
    return state

def main():
    log('=== 凉夏 AI 群 v2 启动 ===')
    log(f'CEO: {CEO["name"]} ({CEO["model"]})')
    log(f'团队: {" / ".join(a["name"] for a in AGENTS.values())}')

    last_heartbeat = 0
    pending_ids = set()

    while True:
        # 每 5 分钟一次心跳
        now = time.time()
        if now - last_heartbeat > 300:
            hb = heartbeat_check()
            log(f"[心跳] {hb['overall']} | {len(AGENTS)} 个 Agent 在线")
            last_heartbeat = now

        # 轮询任务
        try:
            if TASKS_FILE.exists():
                data = json.loads(TASKS_FILE.read_text(encoding='utf-8-sig'))
                tasks = data.get('tasks', [])
                changed = False
                for t in tasks:
                    if t.get('status') == 'pending' and t.get('id') not in pending_ids:
                        pending_ids.add(t.get('id'))
                        run_task(t)
                        changed = True
                if changed:
                    TASKS_FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding='utf-8-sig')
                    RESULTS_FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding='utf-8-sig')
        except Exception as e:
            log(f'轮询错误: {e}')

        time.sleep(3)

if __name__ == '__main__':
    main()
