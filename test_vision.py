import urllib.request, json, base64

API = 'http://localhost:3001/v1'
KEY = 'freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc'

# 1x1 红色 PNG
png_b64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="

for name in ['qwen3-14b', 'qwen3-8b', 'Qwen/Qwen3-8B', 'qwen-plus', 'qwen2.5-vl-72b-instruct', 'qwen-vl-max', 'qwen2-vl-72b-instruct']:
    try:
        req = urllib.request.Request(
            f'{API}/chat/completions',
            data=json.dumps({
                'model': name,
                'messages': [{
                    'role':'user',
                    'content': [
                        {'type':'text', 'text':'这个图是什么颜色?一个字回答'},
                        {'type':'image_url', 'image_url':{'url':f'data:image/png;base64,{png_b64}'}}
                    ]
                }],
                'max_tokens': 30
            }).encode('utf-8'),
            headers={'Content-Type': 'application/json', 'Authorization': f'Bearer {KEY}'}
        )
        resp = urllib.request.urlopen(req, timeout=20)
        data = json.loads(resp.read().decode('utf-8'))
        reply = data.get('choices', [{}])[0].get('message', {}).get('content', '')
        print(f'OK  {name}: {reply[:80]}')
    except urllib.error.HTTPError as e:
        err = e.read().decode('utf-8', errors='replace')[:120]
        print(f'ERR {name} HTTP{e.code}: {err}')
    except Exception as e:
        print(f'ERR {name}: {str(e)[:120]}')
