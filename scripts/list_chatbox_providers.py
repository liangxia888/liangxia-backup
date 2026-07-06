import json
p = r'C:\Users\Administrator\AppData\Roaming\xyz.chatboxapp.app\config.json'
with open(p, encoding='utf-8') as f:
    cfg = json.load(f)
provs = cfg['settings']['providers']
print('Existing providers:')
for k, v in provs.items():
    base = v.get('baseUrl', 'N/A')
    models = v.get('models', [])
    model_ids = [m.get('modelId', '?') for m in models]
    print(f'  {k}: baseUrl={base}')
    print(f'    models: {model_ids[:5]}')
