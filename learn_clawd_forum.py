# -*- coding: utf-8 -*-
"""看 clawd.org.cn/forum 论坛 - 找学习点"""
import subprocess
import time
import sys
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')

URL = 'https://clawd.org.cn/forum/'

print('1. 用 web_fetch 直接抓论坛 HTML')
import urllib.request, json
try:
    req = urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0'})
    resp = urllib.request.urlopen(req, timeout=15)
    html = resp.read().decode('utf-8', errors='replace')
    print('HTML 长: %d 字节' % len(html))
except Exception as e:
    print('web_fetch 失败: %s' % e)
    html = ''

if html:
    print('2. 提取标题、链接、关键词')
    import re
    titles = re.findall(r'<title>([^<]+)</title>', html)[:3]
    print('标题: %s' % titles)
    h1s = re.findall(r'<h[1-4][^>]*>([^<]+)</h[1-4]>', html)
    print('H1/H2: %s' % h1s[:20])
    links = re.findall(r'<a[^>]*href=["\']([^"\']+)["\'][^>]*>([^<]+)</a>', html)
    print('找到 %d 个链接' % len(links))
    for href, text in links[:30]:
        if text.strip() and 'login' not in href.lower() and 'register' not in href.lower():
            print('  %s | %s' % (text[:30], href[:80]))

print('3. 用 Playwright 截图整页')
try:
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True, channel='msedge', executable_path=r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe")
        page = browser.new_page(viewport={'width': 1920, 'height': 1080})
        page.goto(URL, wait_until='domcontentloaded', timeout=20000)
        time.sleep(3)
        content = page.content()
        print('Playwright HTML 长: %d' % len(content))
        # 截整页
        from pathlib import Path
        from datetime import datetime
        OUT = Path(r'D:\OpenClaw\data\.openclaw\workspace\screenshots')
        OUT.mkdir(exist_ok=True)
        ts = datetime.now().strftime('%Y%m%d-%H%M%S')
        full = OUT / ('clawd-fullpage-%s.png' % ts)
        page.screenshot(path=str(full), full_page=True)
        print('整页截图: %s %d KB' % (full, full.stat().st_size/1024))
        # 提取可见文本
        body = page.evaluate('document.body.innerText')
        print('可见文本长: %d' % len(body))
        print('文本前 3000 字:')
        print(body[:3000])
        browser.close()
except Exception as e:
    print('Playwright 失败: %s' % e)

print('=' * 50)
