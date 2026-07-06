"""连通性测试 - 所有 v2 Agent 的模型"""
import urllib.request
import json
import sys
sys.stdout.reconfigure(encoding='utf-8')

API = 'http://localhost:3001/v1'
KEY = 'freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc'

MODELS = [
    ('qwen3-14b', 'CEO/分析师'),
    ('qwen3-8b', '程序员'),
    ('qwen-plus', '写手'),
    ('qwen/qwen3-next-80b-a3b-instruct:free', '通才(新)'),
    ('deepseek-v4-flash-free', '思考者(新)'),
    ('gemini-3.5-flash', '视觉家(新)'),
    # 备份方案
    ('deepseek-ai/deepseek-v4-flash', '思考者备'),
    ('qwen3-coder:480b', '代码强'),
    ('mistral-large-latest', '欧洲强'),
    ('kimi-k2.6', '长文本'),
    ('@cf/openai/gpt-oss-120b', 'GPT-OSS-Cloudflare'),
    ('gpt-oss:120b', 'GPT-OSS-Ollama'),
    ('zai-glm-4.7', 'GLM-4.7'),
    ('minimaxai/minimax-m2.7', 'minimax-M2.7'),
]

print('=' * 60)
for model, role in MODELS:
    try:
        req = urllib.request.Request(
            f'{API}/chat/completions',
            data=json.dumps({
                'model': model,
                'messages': [{'role': 'user', 'content': 'ping'}],
                'max_tokens': 20
            }).encode('utf-8'),
            headers={'Content-Type': 'application/json', 'Authorization': f'Bearer {KEY}'}
        )
        resp = urllib.request.urlopen(req, timeout=15)
        data = json.loads(resp.read().decode('utf-8'))
        reply = data['choices'][0]['message']['content'][:30]
        print(f'OK  {role:20s} | {model:50s} | {reply}')
    except urllib.error.HTTPError as e:
        print(f'ERR {role:20s} | {model:50s} | HTTP{e.code}')
    except Exception as e:
        print(f'ERR {role:20s} | {model:50s} | {str(e)[:30]}')
print('=' * 60)
