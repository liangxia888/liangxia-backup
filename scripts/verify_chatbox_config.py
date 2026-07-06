import json
p = r'C:\Users\Administrator\AppData\Roaming\xyz.chatboxapp.app\config.json'
with open(p, encoding='utf-8') as f:
    cfg = json.load(f)
provs = cfg['settings']['providers']
print(f'Total providers: {len(provs)}')
print('---')
for k, v in provs.items():
    base = v.get('baseUrl', 'N/A')
    api = v.get('apiKey', 'N/A')
    models = [m.get('modelId', '?') for m in v.get('models', [])]
    print(f'{k}')
    print(f'  baseUrl: {base}')
    print(f'  apiKey: {api[:20]}...')
    print(f'  models: {models}')

# 验证您给的端点是否在
target = 'https://proxylm.tripln.top:5000/v1'
target_key_prefix = 'sk-53c7ed22f0754'
found = False
for k, v in provs.items():
    if v.get('baseUrl') == target and v.get('apiKey', '').startswith(target_key_prefix):
        found = True
        print(f'\n✅ 您的 provider 配好了: {k}')
        break
if not found:
    print('\n❌ 没找到您给的端点+密钥')
