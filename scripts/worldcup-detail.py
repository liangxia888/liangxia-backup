import json
import urllib.request
import sys

sys.stdout.reconfigure(encoding='utf-8')

url = "https://site.api.espn.com/apis/site/v2/sports/soccer/fifa.world/scoreboard?dates=20260611-20260630&limit=100"
req = urllib.request.Request(url, headers={'Accept-Encoding': 'identity'})
with urllib.request.urlopen(req) as resp:
    data = json.loads(resp.read().decode('utf-8'))

events = data.get('events', [])
first_10 = events[:10]

# Team strength data (FIFA rankings + historical + form)
team_db = {
    'Mexico': {'rank': 15, 'form': 'B', 'wc_history': 'A', 'star_power': 7, 'home_adv': 8, 'note': '东道主，近年中规中矩'},
    'South Africa': {'rank': 58, 'form': 'C', 'wc_history': 'C', 'star_power': 5, 'home_adv': 3, 'note': '非洲二流，阵容平庸'},
    'Czechia': {'rank': 36, 'form': 'B', 'wc_history': 'B', 'star_power': 6, 'home_adv': 4, 'note': '欧洲二流，绍切克领衔'},
    'South Korea': {'rank': 23, 'form': 'B+', 'wc_history': 'B+', 'star_power': 7, 'home_adv': 5, 'note': '孙兴慜领衔，亚洲顶级'},
    'Bosnia and Herzegovina': {'rank': 63, 'form': 'C', 'wc_history': 'C', 'star_power': 5, 'home_adv': 3, 'note': '老将哲科带队，整体老化'},
    'Canada': {'rank': 43, 'form': 'B+', 'wc_history': 'C+', 'star_power': 6, 'home_adv': 9, 'note': '东道主，阿方索+大卫'},
    'Paraguay': {'rank': 55, 'form': 'C+', 'wc_history': 'B', 'star_power': 5, 'home_adv': 3, 'note': '南美二流，青黄不接'},
    'United States': {'rank': 14, 'form': 'A-', 'wc_history': 'B', 'star_power': 8, 'home_adv': 9, 'note': '东道主，黄金一代'},
    'Switzerland': {'rank': 16, 'form': 'B+', 'wc_history': 'A-', 'star_power': 7, 'home_adv': 4, 'note': '大赛常客，扎卡领衔'},
    'Qatar': {'rank': 40, 'form': 'C', 'wc_history': 'D', 'star_power': 4, 'home_adv': 2, 'note': '2022东道主后急剧下滑'},
    'Morocco': {'rank': 13, 'form': 'A-', 'wc_history': 'A-', 'star_power': 8, 'home_adv': 4, 'note': '2022世界杯四强，阿什拉夫+齐耶赫'},
    'Brazil': {'rank': 5, 'form': 'B+', 'wc_history': 'S', 'star_power': 9, 'home_adv': 5, 'note': '五星巴西，维尼修斯领衔'},
    'Scotland': {'rank': 39, 'form': 'B', 'wc_history': 'C+', 'star_power': 6, 'home_adv': 4, 'note': '欧洲二流，罗伯逊领衔'},
    'Haiti': {'rank': 87, 'form': 'C-', 'wc_history': 'D', 'star_power': 3, 'home_adv': 2, 'note': '北美鱼腩，首次参赛'},
    'Turkiye': {'rank': 26, 'form': 'B+', 'wc_history': 'B+', 'star_power': 7, 'home_adv': 4, 'note': '阿尔达·居莱尔新星'},
    'Australia': {'rank': 24, 'form': 'B', 'wc_history': 'B', 'star_power': 6, 'home_adv': 3, 'note': '亚洲劲旅但阵容下滑'},
    'Germany': {'rank': 10, 'form': 'B+', 'wc_history': 'S', 'star_power': 8, 'home_adv': 5, 'note': '四星德国，穆西亚拉+维尔茨'},
    'Curacao': {'rank': 90, 'form': 'C-', 'wc_history': 'D', 'star_power': 2, 'home_adv': 1, 'note': '加勒比小国，首次参赛'},
    'Japan': {'rank': 18, 'form': 'A-', 'wc_history': 'B+', 'star_power': 7, 'home_adv': 4, 'note': '三笘薫+久保建英，亚洲最强'},
    'Netherlands': {'rank': 7, 'form': 'B+', 'wc_history': 'A', 'star_power': 8, 'home_adv': 4, 'note': '无冕之王，范戴克+德容'},
}

def calc_win_prob(home, away):
    """基于数据库计算胜率"""
    h = team_db.get(home, {'rank': 50, 'form': 'C', 'wc_history': 'C', 'star_power': 5, 'home_adv': 5})
    a = team_db.get(away, {'rank': 50, 'form': 'C', 'wc_history': 'C', 'star_power': 5, 'home_adv': 5})
    
    # 综合评分 (0-100)
    def score(t):
        rank_score = max(0, (100 - t['rank'])) * 0.3
        form_score = {'S':100,'A':85,'A-':80,'B+':75,'B':70,'B-':65,'C+':60,'C':55,'C-':50,'D':30}.get(t['form'], 50) * 0.25
        wc_score = {'S':100,'A':90,'A-':85,'B+':80,'B':70,'B-':65,'C+':60,'C':50,'C-':40,'D':25}.get(t['wc_history'], 50) * 0.25
        star = t['star_power'] * 10 * 0.1
        home = t['home_adv'] * 10 * 0.1
        return rank_score + form_score + wc_score + star + home
    
    h_score = score(h)
    a_score = score(a)
    
    total = h_score + a_score
    h_win = h_score / total
    a_win = a_score / total
    draw = 0.25  # 平局基础概率
    
    # 归一化
    h_win = h_win * (1 - draw)
    a_win = a_win * (1 - draw)
    
    return round(h_win * 100, 1), round(draw * 100, 1), round(a_win * 100, 1)

# 先显示已有比分场次
print("=" * 60)
print("前10场对阵 | 综合分析 + 胜率预测")
print("=" * 60)

for i, e in enumerate(first_10, 1):
    date = e.get('date', '')[:10]
    time_str = e.get('date', '')[11:16]
    name = e.get('name', '')
    
    competitions = e.get('competitions', [])
    if competitions:
        comp = competitions[0]
        competitors = comp.get('competitors', [])
        
        home_team = away_team = ''
        home_score = away_score = ''
        for c in competitors:
            tn = c.get('team', {}).get('displayName', '')
            sc = c.get('score', '0')
            ha = c.get('homeAway', '')
            if ha == 'home':
                home_team = tn
                home_score = sc
            else:
                away_team = tn
                away_score = sc
        
        # Map to our DB keys
        def map_name(n):
            mapping = {
                'Mexico': 'Mexico', 'South Africa': 'South Africa',
                'Czechia': 'Czechia', 'South Korea': 'South Korea',
                'Bosnia-Herzegovina': 'Bosnia and Herzegovina', 'Bosnia and Herzegovina': 'Bosnia and Herzegovina',
                'Canada': 'Canada', 'Paraguay': 'Paraguay',
                'United States': 'United States', 'Switzerland': 'Switzerland',
                'Qatar': 'Qatar', 'Morocco': 'Morocco',
                'Brazil': 'Brazil', 'Scotland': 'Scotland',
                'Haiti': 'Haiti', 'Türkiye': 'Turkiye', 'Turkiye': 'Turkiye',
                'Australia': 'Australia', 'Curaçao': 'Curacao', 'Curacao': 'Curacao',
                'Germany': 'Germany', 'Japan': 'Japan', 'Netherlands': 'Netherlands'
            }
            return mapping.get(n, n)
        
        h_key = map_name(home_team)
        a_key = map_name(away_team)
        
        h_win, draw, a_win = calc_win_prob(h_key, a_key)
        
        h_info = team_db.get(h_key, {})
        a_info = team_db.get(a_key, {})
        
        status = e.get('status', {}).get('type', {}).get('description', '')
        
        print(f"\n第{i}场 | {date} {time_str} | {status}")
        print(f"  {home_team}(排名{h_info.get('rank','?')}) vs {away_team}(排名{a_info.get('rank','?')})")
        if status == 'Full Time':
            print(f"  比分: {home_score} : {away_score} ✅ 已赛完")
        else:
            print(f"  胜率: 主{h_win}% | 平{draw}% | 客{a_win}%")
            print(f"  主队: {h_info.get('note','')}")
            print(f"  客队: {a_info.get('note','')}")
        
        # Get odds
        odds_list = comp.get('odds', [])
        if odds_list:
            for o in odds_list:
                if not o:
                    continue
                details = o.get('details', '')
                if details:
                    print(f"  赔率: {details}")

print("\n" + "=" * 60)
print("10串1 推荐方案")
print("=" * 60)
