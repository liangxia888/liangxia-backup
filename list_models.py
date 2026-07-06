import urllib.request, json

# 查聚合 API 下的所有模型
url = 'http://localhost:3001/v1/models'
req = urllib.request.Request(url, headers={'Authorization': 'Bearer freellmapi-caee5aa88c0025c8a11967755ed731c7ab51fa603ff0f5dc'})
try:
    resp = urllib.request.urlopen(req, timeout=10)
    data = json.loads(resp.read().decode('utf-8'))
    print('Total models:', len(data.get('data', [])))
    for m in data.get('data', []):
        print(f"  - id={m.get('id')!r}  owned_by={m.get('owned_by', '?')}")
except Exception as e:
    print('Error:', e)
