import json
from collections import Counter

with open(r"D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json", "r", encoding="utf-8-sig") as f:
    data = json.load(f)

last20 = data[-20:]
last50 = data[-50:]
latest = data[-1]

lines = []
lines.append(f"=== 福彩3D每日分析报告 ===")
lines.append(f"数据范围: {data[0]['period']} ~ {data[-1]['period']} (共{len(data)}期)")
lines.append(f"最新一期: {latest['period']} => {latest['nums'][0]} {latest['nums'][1]} {latest['nums'][2]}")
lines.append("")

# 1. Frequency analysis
lines.append("【号码频率·近20期】")
for pos, name in enumerate(["百位", "十位", "个位"]):
    freq = Counter(d["nums"][pos] for d in last20)
    top3 = freq.most_common(3)
    line = " ".join(f"{n}({c}次)" for n, c in top3)
    cold = [i for i in range(10) if freq.get(i, 0) == 0]
    lines.append(f"  {name} 热号: {line} | 冷号: {','.join(str(x) for x in cold) if cold else '无'}")

lines.append("")
lines.append("【号码频率·近50期】")
for pos, name in enumerate(["百位", "十位", "个位"]):
    freq = Counter(d["nums"][pos] for d in last50)
    top3 = freq.most_common(3)
    line = " ".join(f"{n}({c}次)" for n, c in top3)
    lines.append(f"  {name} 热号: {line}")

# 2. Odd/Even
lines.append("")
lines.append("【奇偶形态·近20期】")
oe_patterns = []
for d in last20:
    p = "".join("奇" if n % 2 else "偶" for n in d["nums"])
    oe_patterns.append(p)
oe_cnt = Counter(oe_patterns)
for p, c in oe_cnt.most_common():
    lines.append(f"  {p}: {c}次")
lines.append(f"  最近5期: {' | '.join(oe_patterns[-5:])}")

# 3. Big/Small
lines.append("")
lines.append("【大小形态·近20期】(0-4小, 5-9大)")
bs_patterns = []
for d in last20:
    p = "".join("大" if n >= 5 else "小" for n in d["nums"])
    bs_patterns.append(p)
bs_cnt = Counter(bs_patterns)
for p, c in bs_cnt.most_common():
    lines.append(f"  {p}: {c}次")
lines.append(f"  最近5期: {' | '.join(bs_patterns[-5:])}")

# 4. Sum
lines.append("")
lines.append("【和值分析·近20期】")
sums = [sum(d["nums"]) for d in last20]
sum_cnt = Counter(sums)
lines.append(f"  和值范围: {min(sums)} ~ {max(sums)}")
lines.append(f"  平均和值: {sum(sums)/len(sums):.1f}")
top5_sums = sum_cnt.most_common(5)
lines.append(f"  高频和值: {' '.join(f'{s}({c}次)' for s,c in top5_sums)}")
lines.append(f"  最近5期和值: {', '.join(str(s) for s in sums[-5:])}")

# 5. Span
lines.append("")
lines.append("【跨度分析·近20期】")
spans = [max(d["nums"]) - min(d["nums"]) for d in last20]
span_cnt = Counter(spans)
lines.append(f"  跨度范围: {min(spans)} ~ {max(spans)}")
top5_spans = span_cnt.most_common(5)
lines.append(f"  高频跨度: {' '.join(f'{s}({c}次)' for s,c in top5_spans)}")
lines.append(f"  最近5期跨度: {', '.join(str(s) for s in spans[-5:])}")

# 6. Missing (遗漏)
lines.append("")
lines.append("【遗漏分析】")
for pos, name in enumerate(["百位", "十位", "个位"]):
    last_seen = {}
    for i, d in enumerate(data):
        last_seen[d["nums"][pos]] = i
    missing = {}
    for n in range(10):
        if n in last_seen:
            missing[n] = len(data) - 1 - last_seen[n]
        else:
            missing[n] = len(data)
    top_miss = sorted(missing.items(), key=lambda x: -x[1])[:3]
    lines.append(f"  {name} 高遗漏: {' '.join(f'{n}(遗漏{m}期)' for n,m in top_miss)}")

# 7. 012 road
lines.append("")
lines.append("【012路分析·近20期】")
for pos, name in enumerate(["百位", "十位", "个位"]):
    road = [d["nums"][pos] % 3 for d in last20]
    road_cnt = Counter(road)
    lines.append(f"  {name}: 0路={road_cnt.get(0,0)}次 1路={road_cnt.get(1,0)}次 2路={road_cnt.get(2,0)}次")

# 8. Recent trend
lines.append("")
lines.append("【近期走势·近10期】")
for d in data[-10:]:
    nums_str = f"{d['nums'][0]} {d['nums'][1]} {d['nums'][2]}"
    s = sum(d["nums"])
    sp = max(d["nums"]) - min(d["nums"])
    oe = "".join("奇" if n % 2 else "偶" for n in d["nums"])
    bs = "".join("大" if n >= 5 else "小" for n in d["nums"])
    lines.append(f"  {d['period']}: {nums_str} | 和值{s} 跨度{sp} {oe} {bs}")

with open(r"D:\OpenClaw\data\.openclaw\workspace\cache\fc3d-report.txt", "w", encoding="utf-8-sig") as f:
    f.write("\n".join(lines))

print("\n".join(lines))
