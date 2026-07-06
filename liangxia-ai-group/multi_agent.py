# 凉夏 AI 群 - 多 Agent 派活系统
# 主 Agent = 凉夏
# 子 Agent 池 = 写手/分析师/程序员
# 老板微信发指令 → 凉夏派活 → 子 Agent 并行干 → 汇总

import json
import re
import subprocess
from datetime import datetime
from pathlib import Path

BASE = Path(r'D:\OpenClaw\data\.openclaw\workspace\liangxia-ai-group')
LOG_FILE = BASE / 'multi-agent.log'
TASKS_FILE = BASE / 'tasks.json'
RESULTS_FILE = BASE / 'results.json'

AGENTS = {
    'writer': {
        'name': '写手',
        'skills': ['写', '改', '翻译', '润色', '文案', '报告', '总结', '文章', 'story', 'write', 'translate'],
        'model': 'qwen-plus',  # 中文写作强
        'system': '你是一个专业的中文写手，擅长文案/报告/翻译/润色。简洁、精准、有文采。'
    },
    'analyst': {
        'name': '分析师',
        'skills': ['分析', '查', '统计', '算', '预测', '对比', '排名', 'analyze', 'check', 'compare'],
        'model': 'qwen3-14b',  # 推理强
        'system': '你是一个数据分析师，擅长统计分析/逻辑推理/趋势预测。给出数字和依据。'
    },
    'coder': {
        'name': '程序员',
        'skills': ['代码', '脚本', '程序', '跑', '执行', 'code', 'script', 'run', 'python', 'powershell'],
        'model': 'qwen3-8b',  # 代码够用
        'system': '你是一个专业程序员，Python/PowerShell/JavaScript 都能写。代码要可运行、有注释。'
    }
}

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    with open(LOG_FILE, 'a', encoding='utf-8-sig') as f:
        f.write(f'[{ts}] {msg}\n')
    print(f'[{ts}] {msg}', flush=True)

def classify_intent(text):
    """凉夏的派活逻辑：根据关键词分配子 Agent"""
    text_lower = text.lower()
    scores = {}
    for agent_id, info in AGENTS.items():
        score = sum(1 for skill in info['skills'] if skill in text or skill in text_lower)
        scores[agent_id] = score
    # 选最高分
    if max(scores.values()) > 0:
        return max(scores, key=scores.get)
    # 默认给分析师（最通用）
    return 'analyst'

def call_llm(model, system, user_msg, max_tokens=1000):
    """调 FreeLLMAPI"""
    import urllib.request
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

def run_task(task):
    """主派活逻辑"""
    log(f"New task: {task.get('id')} type={task.get('type')}")
    text = task.get('message', '')

    # 决定派给谁
    if task.get('type') == 'auto':
        agent_id = classify_intent(text)
    else:
        agent_id = task.get('type', 'analyst')

    agent = AGENTS.get(agent_id, AGENTS['analyst'])
    log(f"Assign to: {agent['name']} (model={agent['model']})")

    # 子 Agent 执行
    result = call_llm(
        model=agent['model'],
        system=agent['system'],
        user_msg=text,
        max_tokens=1500
    )

    task['agent'] = agent_id
    task['agent_name'] = agent['name']
    task['result'] = result
    task['status'] = 'done'
    task['completedAt'] = datetime.now().isoformat()
    log(f"Done: {task['id']} (len={len(result)})")
    return task

def main():
    log('LiangXia AI Group started')
    print('Listening for tasks in tasks.json...', flush=True)

    # 已有任务
    pending_ids = set()
    if TASKS_FILE.exists():
        try:
            data = json.loads(TASKS_FILE.read_text(encoding='utf-8-sig'))
            for t in data.get('tasks', []):
                pending_ids.add(t.get('id'))
        except: pass

    while True:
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
            log(f'ERROR: {e}')
        import time
        time.sleep(3)

if __name__ == '__main__':
    main()
