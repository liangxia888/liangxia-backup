import urllib.request, json

API = 'http://localhost:3001/v1'
KEY = 'freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc'

candidates = [
    'qwen3-8b', 'qwen3-14b', 'Qwen/Qwen3-8B', 'Qwen/Qwen2.5-7B-Instruct',
    'qwen/qwen3-next-80b-a3b-instruct:free', 'qwen3-coder:480b',
    'qwen-plus', 'qwen-turbo', 'auto'
]

for name in candidates:
    try:
        req = urllib.request.Request(
            f'{API}/chat/completions',
            data=json.dumps({
                'model': name,
                'messages': [{'role':'user','content':'hi, 1+1=?'}],
                'max_tokens': 30
            }).encode('utf-8'),
            headers={'Content-Type': 'application/json', 'Authorization': f'Bearer {KEY}'}
        )
        resp = urllib.request.urlopen(req, timeout=20)
        data = json.loads(resp.read().decode('utf-8'))
        reply = data.get('choices', [{}])[0].get('message', {}).get('content', '')
        print(f"OK  {name}: {reply[:80]}")
    except urllib.error.HTTPError as e:
        err = e.read().decode('utf-8', errors='replace')[:150]
        print(f"ERR {name} HTTP{e.code}: {err}")
    except Exception as e:
        print(f"ERR {name}: {e}")
