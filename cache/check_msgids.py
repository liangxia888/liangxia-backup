import re, datetime
content = open(r'D:\OpenClaw\data\.openclaw\workspace\memory\2026-07-05.md', encoding='utf-8').read()
pattern = r'openclaw-weixin:\d+-[a-f0-9]+'
matches = re.findall(pattern, content)
unique = list(dict.fromkeys(matches))
def ts(m):
    return int(m.split(':')[1].split('-')[0])
unique_sorted = sorted(unique, key=ts)
print('All messageIds (recent 10):')
for m in unique_sorted[-10:]:
    t = ts(m)
    dt = datetime.datetime.fromtimestamp(t/1000)
    print(f"  {dt.strftime('%Y-%m-%d %H:%M:%S')}  {m}")
print(f"Total: {len(unique)}")