import json

# 1. 改 openclaw.json 默认
with open(r'C:\Users\Administrator\.openclaw\config\openclaw.json', 'r', encoding='utf-8-sig') as f:
    cfg = json.load(f)
cfg['agents']['defaults']['model']['primary'] = 'custom-localhost-3001-v1/qwen3-14b'
with open(r'C:\Users\Administrator\.openclaw\config\openclaw.json', 'w', encoding='utf-8') as f:
    json.dump(cfg, f, ensure_ascii=False, indent=2)
print('openclaw.json: default ->', cfg['agents']['defaults']['model']['primary'])

# 2. 改 models.json：把 localhost-3001 的 auto 改成 qwen3-14b
with open(r'C:\Users\Administrator\.openclaw\agents\main\agent\models.json', 'r', encoding='utf-8-sig') as f:
    models = json.load(f)
prov = models['providers']['custom-localhost-3001-v1']
prov['models'][0]['id'] = 'qwen3-14b'
prov['models'][0]['name'] = 'Qwen3-14B (聚合)'
with open(r'C:\Users\Administrator\.openclaw\agents\main\agent\models.json', 'w', encoding='utf-8') as f:
    json.dump(models, f, ensure_ascii=False, indent=2)
print('models.json: localhost-3001 auto ->', prov['models'][0]['id'])
