import urllib.request, json

API_BASE = 'https://llmforward.tripln.top/v1'
API_KEY = 'sk-53c7ed22f0754085ba9d5c8a6ed2eb03096c91d3c8d512a28127f1049ca299c7'

# 1. 列模型
print("=== /v1/models ===")
try:
    req = urllib.request.Request(f'{API_BASE}/models', headers={'Authorization': f'Bearer {API_KEY}'})
    resp = urllib.request.urlopen(req, timeout=15)
    data = json.loads(resp.read().decode('utf-8'))
    if 'data' in data:
        for m in data['data']:
            print(f"  - {m.get('id', '?')} ({m.get('owned_by', '?')})")
    else:
        print(json.dumps(data, ensure_ascii=False)[:1000])
except Exception as e:
    print('Error:', e)

# 2. 试几个常见名字
for name in ['Qwen3.6', 'qwen3.6', 'qwen-3.6', 'Qwen-3-6', 'Qwen3-6', 'Qwen3.6-72B', 'qwen-3-6-72b', 'MiniMax-M3', 'Qwen3.5', 'Qwen2.5', 'qwen-max']:
    print(f"\n=== chat test: {name} ===")
    try:
        req = urllib.request.Request(
            f'{API_BASE}/chat/completions',
            data=json.dumps({
                'model': name,
                'messages': [{'role':'user','content':'ping'}],
                'max_tokens': 20
            }).encode('utf-8'),
            headers={'Content-Type': 'application/json', 'Authorization': f'Bearer {API_KEY}'}
        )
        resp = urllib.request.urlopen(req, timeout=15)
        data = json.loads(resp.read().decode('utf-8'))
        print(f"  ✅ {name} OK: {data.get('choices', [{}])[0].get('message', {}).get('content', '')[:60]}")
    except urllib.error.HTTPError as e:
        err = e.read().decode('utf-8')[:200]
        print(f"  ❌ {name} HTTP {e.code}: {err}")
    except Exception as e:
        print(f"  ❌ {name} Error: {e}")
