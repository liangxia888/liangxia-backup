"""douyin_parse.py - 解析抖音视频页面"""
import urllib.request, urllib.parse, re, json, sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

VIDEO_URL = 'https://www.iesdouyin.com/share/video/7618837657095464064/?region=CN&mid=7613095230878796559&u_code=11ik9m98g'
UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'

req = urllib.request.Request(VIDEO_URL, headers={
    'User-Agent': UA,
    'Referer': 'https://v.douyin.com/',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
})

try:
    resp = urllib.request.urlopen(req, timeout=15)
    body = resp.read().decode('utf-8', errors='replace')
    print(f'页面长度: {len(body)} bytes')
    
    # 保存
    with open('D:/OpenClaw/data/.openclaw/workspace/cache/douyin-video.html', 'w', encoding='utf-8') as f:
        f.write(body)
    print('已保存 HTML')
    
    # 找字段
    fields = ['desc', 'nickname', 'aweme_id', 'create_time', 'video_duration', 
              'signature', 'follower_count', 'total_favorited', 'aweme_count',
              'share_url', 'video_url', 'play_addr', 'cover_url']
    for k in fields:
        m = re.search(rf'"{k}"\s*:\s*("(?:[^"\\]|\\.)*"|\d+)', body)
        if m:
            val = m.group(1)
            if val.startswith('"'):
                val = json.loads(val)
            if len(str(val)) > 300:
                val = str(val)[:300] + '...'
            print(f'{k}: {val}')
    
    # 找 window._ROUTER_DATA
    m = re.search(r'window\._ROUTER_DATA\s*=\s*', body)
    if m:
        print(f'\nwindow._ROUTER_DATA 在位置 {m.end()}')
        # 找结尾
        rest = body[m.end():m.end()+5000]
        print(rest[:500])
except Exception as e:
    print(f'ERR: {e}')