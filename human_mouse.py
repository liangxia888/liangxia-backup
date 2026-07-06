"""
human_mouse.py - 像真人一样操作鼠标
特性:
1. 贝塞尔曲线移动 (非直线, 有弧度)
2. ease-in-out 速度曲线 (S 形加速/减速)
3. 随机停顿 (模拟思考)
4. 微抖动 (亚像素)
5. 不规则点击 (偏离中心 + 随机时长)
"""
import pyautogui
import random
import time
import math

# 安全设置
pyautogui.FAILSAFE = True
pyautogui.PAUSE = 0  # 不加额外延迟 (我们自己控制)

def ease_in_out(t):
    """S 形加速/减速 (像真人)"""
    return t * t * (3 - 2 * t)  # smoothstep

def ease_out(t):
    """开头快, 结尾慢 (像抛物线落下)"""
    return 1 - (1 - t) ** 2

def bezier_point(t, p0, p1, p2):
    """二阶贝塞尔曲线点"""
    x = (1-t)**2 * p0[0] + 2*(1-t)*t*p1[0] + t**2 * p2[0]
    y = (1-t)**2 * p0[1] + 2*(1-t)*t*p1[1] + t**2 * p2[1]
    return (x, y)

def human_move(x, y, duration=None, jitter=True, steps=None):
    """
    像真人一样移动鼠标到 (x, y)
    - 贝塞尔曲线 (带控制点弧度)
    - 速度 ease-in-out
    - 随机停顿
    - 微抖动
    """
    x = int(x); y = int(y)
    start = pyautogui.position()
    if start == (x, y):
        return
    
    # 距离
    dist = math.hypot(x - start[0], y - start[1])
    if dist < 5:
        # 太近直接移
        pyautogui.moveTo(x, y, duration=0.05)
        return
    
    # 持续时间: 距离越远时间越长, 但人不会匀速, 所以 base 0.5-1.5s
    if duration is None:
        duration = min(2.0, 0.3 + dist / 800)
    
    # 步数
    if steps is None:
        steps = max(20, int(duration * 60))  # 60fps
    
    # 控制点 (制造弧度)
    mid_x = (start[0] + x) / 2
    mid_y = (start[1] + y) / 2
    # 弧度偏移 (垂直于起点终点)
    dx = x - start[0]
    dy = y - start[1]
    perp_x = -dy / dist
    perp_y = dx / dist
    # 弧度 5-15% 距离, 随机方向
    arc = random.uniform(0.05, 0.15) * dist * random.choice([-1, 1])
    ctrl_x = mid_x + perp_x * arc
    ctrl_y = mid_y + perp_y * arc
    
    # 移动
    step_time = duration / steps
    for i in range(steps + 1):
        t = i / steps
        # ease
        t_eased = ease_in_out(t)
        # bezier
        bx, by = bezier_point(t_eased, start, (ctrl_x, ctrl_y), (x, y))
        # 抖动
        if jitter and 0 < t < 1:
            bx += random.uniform(-1, 1)
            by += random.uniform(-1, 1)
        pyautogui.moveTo(bx, by, duration=0, _pause=False)
        time.sleep(step_time)
    
    # 移动完停顿 (像人在想)
    time.sleep(random.uniform(0.05, 0.2))
    
    # 终点微抖 (像人手不稳)
    if jitter:
        pyautogui.moveRel(random.randint(-2, 2), random.randint(-2, 2), 
                          duration=0.05, _pause=False)
        time.sleep(random.uniform(0.02, 0.08))
        pyautogui.moveTo(x, y, duration=0.05, _pause=False)

def human_click(x=None, y=None, button='left', click_count=1):
    """
    像真人一样点击
    - 不规则位置 (偏离中心)
    - 按下/松开不同时长
    """
    if x is not None and y is not None:
        # 点击位置随机偏移
        ox = x + random.randint(-3, 3)
        oy = y + random.randint(-3, 3)
        human_move(ox, oy)
    
    for _ in range(click_count):
        pyautogui.mouseDown(button=button)
        time.sleep(random.uniform(0.05, 0.18))
        pyautogui.mouseUp(button=button)
        if click_count > 1:
            time.sleep(random.uniform(0.08, 0.2))

def human_double_click(x=None, y=None):
    human_click(x, y, click_count=2)

def human_right_click(x=None, y=None):
    human_click(x, y, button='right')

def human_drag(start_x, start_y, end_x, end_y, duration=None):
    """像真人一样拖拽"""
    start_x, start_y = int(start_x), int(start_y)
    end_x, end_y = int(end_x), int(end_y)
    
    # 移到起点
    human_move(start_x, start_y)
    time.sleep(random.uniform(0.1, 0.3))
    
    # 按下
    pyautogui.mouseDown()
    time.sleep(random.uniform(0.1, 0.2))
    
    # 拖 (慢一点)
    if duration is None:
        dist = math.hypot(end_x - start_x, end_y - start_y)
        duration = min(2.0, 0.5 + dist / 400)
    
    steps = max(30, int(duration * 60))
    step_time = duration / steps
    mid_x = (start_x + end_x) / 2
    mid_y = (start_y + end_y) / 2
    dx = end_x - start_x
    dy = end_y - start_y
    dist = math.hypot(dx, dy)
    perp_x = -dy / dist if dist else 0
    perp_y = dx / dist if dist else 0
    arc = random.uniform(0.05, 0.1) * dist * random.choice([-1, 1])
    ctrl_x = mid_x + perp_x * arc
    ctrl_y = mid_y + perp_y * arc
    
    for i in range(steps + 1):
        t = i / steps
        t_eased = ease_out(t)  # 拖拽用 ease-out
        bx = (1-t_eased)**2 * start_x + 2*(1-t_eased)*t_eased*ctrl_x + t_eased**2 * end_x
        by = (1-t_eased)**2 * start_y + 2*(1-t_eased)*t_eased*ctrl_y + t_eased**2 * end_y
        bx += random.uniform(-1, 1)
        by += random.uniform(-1, 1)
        pyautogui.moveTo(bx, by, duration=0, _pause=False)
        time.sleep(step_time)
    
    # 松开
    pyautogui.mouseUp()
    time.sleep(random.uniform(0.05, 0.15))

def human_type(text, wpm=None):
    """
    像真人一样打字
    - 随机间隔
    - 偶尔打错回退 (可选)
    """
    if wpm is None:
        wpm = random.randint(40, 80)  # 40-80 字/分钟
    
    char_time = 60.0 / (wpm * 5)  # 中文字符
    for ch in text:
        # 偶尔长停顿 (像在想)
        if random.random() < 0.05:
            time.sleep(random.uniform(0.5, 1.5))
        # 偶尔极快 (熟悉的话)
        elif random.random() < 0.1:
            time.sleep(char_time * 0.3)
        else:
            time.sleep(char_time * random.uniform(0.7, 1.5))
        pyautogui.write(ch, interval=0)  # 不用 pyautogui 自己的间隔

# 测试
if __name__ == '__main__':
    print('测试 human_mouse:')
    print('1. 移到屏幕中心')
    w, h = pyautogui.size()
    human_move(w // 2, h // 2)
    print('2. 点击中心')
    human_click(w // 2, h // 2)
    print('OK')
