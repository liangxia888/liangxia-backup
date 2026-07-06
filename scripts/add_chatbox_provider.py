import json
import uuid
from pathlib import Path

p = Path(r'C:\Users\Administrator\AppData\Roaming\xyz.chatboxapp.app\config.json')
cfg = json.loads(p.read_text(encoding='utf-8'))

# 备份
backup = p.with_suffix('.json.bak')
backup.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding='utf-8')
print(f'Backup: {backup}')

# 新 provider ID
new_id = f"custom-provider-{uuid.uuid4()}"
print(f'New provider ID: {new_id}')

# 加新 provider
new_provider = {
    "id": new_id,
    "type": "custom",
    "name": "proxylm",
    "baseUrl": "https://proxylm.tripln.top:5000/v1",
    "apiKey": "sk-53c7ed22f0754085ba9d5c8a6ed2eb03096c91d3c8d512a28127f1049ca299c7",
    "models": [
        {
            "modelId": "MiniMax-M3",
            "name": "MiniMax-M3",
            "modelType": "chat",
            "maxContext": 200000,
            "maxTokens": 8192
        }
    ]
}

cfg['settings']['providers'][new_id] = new_provider
# 同时加到 selectedModel（让用户看到）
if 'selectedModel' not in cfg['settings']:
    cfg['settings']['selectedModel'] = {}
cfg['settings']['selectedModel'][new_id] = new_provider['models'][0]

# 写回
p.write_text(json.dumps(cfg, ensure_ascii=False, indent=2), encoding='utf-8')
print('Updated config.json')
print(f'Total providers now: {len(cfg["settings"]["providers"])}')
