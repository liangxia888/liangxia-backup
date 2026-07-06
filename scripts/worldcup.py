import json
import urllib.request
import sys

sys.stdout.reconfigure(encoding='utf-8')

url = "https://site.api.espn.com/apis/site/v2/sports/soccer/fifa.world/scoreboard?dates=20260611-20260630&limit=100"
req = urllib.request.Request(url, headers={'Accept-Encoding': 'identity'})
with urllib.request.urlopen(req) as resp:
    data = json.loads(resp.read().decode('utf-8'))

events = data.get('events', [])
print(f"Total events: {len(events)}")
print()

for e in events:
    date = e.get('date', '')[:10]
    time = e.get('date', '')[11:16]
    name = e.get('name', '')
    status = e.get('status', {}).get('type', {}).get('description', '')
    
    # Get scores
    competitions = e.get('competitions', [])
    score_str = ""
    if competitions:
        competitors = competitions[0].get('competitors', [])
        scores = []
        for c in competitors:
            team = c.get('team', {}).get('displayName', '?')
            score = c.get('score', '?')
            scores.append(f"{team} {score}")
        score_str = " vs ".join(scores)
    
    print(f"{date} {time} | {name} | {status} | {score_str}")
