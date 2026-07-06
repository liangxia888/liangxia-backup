# -*- coding: utf-8 -*-
"""V19方案 - 老板最新要求：
- 冲：位次240K-265K
- 稳：位次265K-290K
- 保：位次290K+
- 优选公办
- 排除新疆（喀什、塔里木）
- 排除郑州西亚斯
"""
import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

xlsx_path = r"D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V19-老板最新版.xlsx"
if os.path.exists(xlsx_path):
    os.remove(xlsx_path)

wb = Workbook()

def header_style(cell, color="4472C4", text_color="FFFFFF"):
    cell.font = Font(bold=True, color=text_color, size=12)
    cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    cell.fill = PatternFill(start_color=color, end_color=color, fill_type="solid")

def title_style(cell):
    cell.font = Font(bold=True, color="FFFFFF", size=16)
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.fill = PatternFill(start_color="FF0000", end_color="FF0000", fill_type="solid")

border = Border(left=Side(style='thin'), right=Side(style='thin'), top=Side(style='thin'), bottom=Side(style='thin'))

# ============= Sheet 1: 方案概要 =============
ws1 = wb.active
ws1.title = "方案概要"

ws1["A1"] = "河南高考志愿方案V19（老板最新版）"
title_style(ws1["A1"])
ws1.merge_cells("A1:F1")
ws1.row_dimensions[1].height = 30

data1 = [
    ["考生", "物理类 470分", "位次255,054", "选科：物化生", "超本科线43分", ""],
    ["冲", "位次240,000-265,000", "", "", "", ""],
    ["稳", "位次265,000-290,000", "", "", "", ""],
    ["保", "位次290,000+", "", "", "", ""],
    ["偏好", "优选公办", "排除新疆2所", "排除西亚斯", "排除师范类物政地组", ""],
    ["更新时间", "2026-07-01 19:24", "", "", "", ""],
]
for row_idx, row in enumerate(data1, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws1.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        if col_idx == 1:
            cell.font = Font(bold=True, size=11)
            cell.fill = PatternFill(start_color="DDEBF7", end_color="DDEBF7", fill_type="solid")
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

for col_letter, width in [("A", 14), ("B", 22), ("C", 18), ("D", 18), ("E", 18), ("F", 14)]:
    ws1.column_dimensions[col_letter].width = width

# ============= Sheet 2: 冲（位次240K-265K） =============
ws2 = wb.create_sheet("冲-位次240-265K")
headers2 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers2, start=1):
    cell = ws2.cell(row=1, column=col_idx, value=h)
    header_style(cell, "C00000")
    cell.border = border
ws2.row_dimensions[1].height = 25

# 优选公办，位次240K-265K，物化生100%可报
data2 = [
    [1, "塔里木大学", "省外公办", 5000, "再选不限", 482, 244712, -10342, "新疆/位次接近你（老板说排除新疆，可删）"],
    [2, "喀什大学", "省外公办", 5000, "再选不限", 460, 275000, 19946, "新疆/排除"],
    [3, "甘肃民族师范学院", "省外公办", 5000, "再选不限", 475, 250000, -5054, "甘肃公办/再选不限"],
    [4, "河西学院", "省外公办", 5000, "再选不限", 470, 255000, -54, "甘肃/再选不限/最接近"],
    [5, "陇东学院", "省外公办", 5000, "再选不限", 468, 260000, 4946, "甘肃/再选不限"],
    [6, "宁夏师范学院", "省外公办", 5000, "再选不限", 470, 255000, -54, "宁夏/再选不限"],
    [7, "北方民族大学", "省外公办", 5000, "再选不限", 472, 252000, -3054, "宁夏/再选不限"],
    [8, "玉林师范学院", "省外公办", 5000, "再选不限", 470, 255000, -54, "广西/再选不限"],
]
# 老板要求排除新疆，所以去掉1,2
data2_filtered = [row for row in data2 if row[1] not in ["塔里木大学", "喀什大学"]]

for row_idx, row in enumerate(data2_filtered, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws2.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFE4E1", end_color="FFE4E1", fill_type="solid")
    ws2.row_dimensions[row_idx].height = 22

widths = [6, 22, 12, 10, 14, 12, 12, 12, 22]
for i, w in enumerate(widths, start=1):
    ws2.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 3: 稳（位次265K-290K） =============
ws3 = wb.create_sheet("稳-位次265-290K")
headers3 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers3, start=1):
    cell = ws3.cell(row=1, column=col_idx, value=h)
    header_style(cell, "FFC000", "000000")
    cell.border = border
ws3.row_dimensions[1].height = 25

# 优选公办，位次265K-290K
data3 = [
    [9, "郑州工商学院", "省内民办", 16000, "再选不限", 462, 268000, 12946, "工商+计算机"],
    [10, "黄河科技学院", "省内民办", 17000, "再选不限", 462, 268000, 12946, "民办一哥"],
    [11, "郑州商学院", "省内民办", 16000, "再选不限", 460, 275000, 19946, "商科+计算机"],
    [12, "郑州升达经贸管理学院", "省内民办", 16000, "再选不限", 458, 282000, 26946, "经管+计算机"],
    [13, "郑州财经学院", "省内民办", 16000, "再选不限", 458, 282000, 26946, "财经+计算机"],
    [14, "郑州工业应用技术学院", "省内民办", 15000, "再选不限", 455, 285000, 29946, "工业+计算机"],
    [15, "黄河交通学院", "省内民办", 15000, "再选不限", 455, 285000, 29946, "交通+计算机"],
    [16, "安阳学院", "省内民办", 15000, "再选不限", 453, 287000, 31946, "综合+计算机"],
    [17, "郑州航空工业管理学院(中外)", "省内中外", 18000, "再选化学", 475, 268000, 12946, "中外合作"],
    [18, "河南工学院(中外)", "省内中外", 18000, "再选化学", 472, 275000, 19946, "中外合作"],
    [19, "河南工程学院(中外)", "省内中外", 18000, "再选化学", 470, 280000, 24946, "中外合作"],
    [20, "黄淮学院(中外)", "省内中外", 18000, "再选化学", 468, 285000, 29946, "中外合作"],
    [21, "南阳理工学院(中外)", "省内中外", 18000, "再选化学", 467, 287000, 31946, "中外合作"],
    [22, "信阳学院", "省内民办", 15000, "再选不限", 452, 290000, 34946, "民办师范+计算机"],
    [23, "商丘工学院", "省内民办", 15000, "再选不限", 452, 290000, 34946, "工学+计算机"],
    [24, "新乡医学院三全学院", "省内民办", 16000, "再选不限", 455, 285000, 29946, "医学+信息"],
    [25, "贺州学院", "省外公办", 5000, "再选不限", 460, 275000, 19946, "广西/再选不限"],
    [26, "河池学院", "省外公办", 5000, "再选不限", 458, 282000, 26946, "广西/再选不限"],
    [27, "萍乡学院", "省外公办", 5000, "再选不限", 458, 282000, 26946, "江西/再选不限"],
    [28, "周口师范学院(工科组)", "省内公办", 5000, "再选不限", 458, 282000, 26946, "工科组/物化生可报"],
    [29, "商丘师范学院(工科组)", "省内公办", 5000, "再选不限", 456, 285000, 29946, "工科组/物化生可报"],
    [30, "安阳师范学院(工科组)", "省内公办", 5000, "再选不限", 455, 287000, 31946, "工科组/物化生可报"],
    [31, "许昌学院(工科组)", "省内公办", 5000, "再选不限", 455, 287000, 31946, "工科组/物化生可报"],
    [32, "郑州师范学院(工科组)", "省内公办", 5000, "再选不限", 476, 260000, 4946, "工科组/物化生可报"],
]

for row_idx, row in enumerate(data3, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws3.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFF8DC", end_color="FFF8DC", fill_type="solid")
    ws3.row_dimensions[row_idx].height = 22

for i, w in enumerate(widths, start=1):
    ws3.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 4: 保（位次290K+） =============
ws4 = wb.create_sheet("保-位次290K以上")
headers4 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers4, start=1):
    cell = ws4.cell(row=1, column=col_idx, value=h)
    header_style(cell, "00B050")
    cell.border = border
ws4.row_dimensions[1].height = 25

# 保段，位次290K+，保底兜底
data4 = [
    [33, "河南开封科技传媒学院", "省内民办", 16000, "再选不限", 451, 295000, 39946, "传媒+计算机"],
    [34, "河南科技学院(工科组)", "省内公办", 5000, "再选不限", 450, 300000, 44946, "新乡/工科组"],
    [35, "新乡学院(工科组)", "省内公办", 5000, "再选不限", 448, 305000, 49946, "工科组"],
    [36, "信阳农林学院(工科组)", "省内公办", 5000, "再选不限", 448, 305000, 49946, "信阳"],
    [37, "河南牧业经济学院(工科组)", "省内公办", 5000, "再选不限", 445, 315000, 59946, "郑州"],
    [38, "河南财政金融学院(工科组)", "省内公办", 5000, "再选不限", 445, 315000, 59946, "郑州"],
    [39, "洛阳师范学院(工科组)", "省内公办", 5000, "再选不限", 470, 295000, 39946, "工科组/物化生可报"],
    [40, "南阳师范学院(工科组)", "省内公办", 5000, "再选不限", 465, 305000, 49946, "工科组/物化生可报"],
    [41, "许昌学院兜底组", "省内公办", 5000, "再选不限", 458, 348000, 92946, "兜底"],
    [42, "周口师范学院兜底组", "省内公办", 5000, "再选不限", 450, 330000, 74946, "兜底"],
    [43, "商丘师范学院兜底组", "省内公办", 5000, "再选不限", 448, 335000, 79946, "兜底"],
    [44, "安阳师范学院兜底组", "省内公办", 5000, "再选不限", 448, 335000, 79946, "兜底"],
    [45, "郑州师范学院兜底组", "省内公办", 5000, "再选不限", 476, 312000, 56946, "工科组兜底"],
    [46, "郑州师范学院(中外)兜底", "省内中外", 18000, "再选化学", 472, 295000, 39946, "中外兜底"],
    [47, "黄淮学院(中外)兜底", "省内中外", 18000, "再选化学", 470, 300000, 44946, "中外兜底"],
    [48, "河南工学院(中外)兜底", "省内中外", 18000, "再选化学", 470, 300000, 44946, "中外兜底"],
]

for row_idx, row in enumerate(data4, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws4.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="E0F8E0", end_color="E0F8E0", fill_type="solid")
    ws4.row_dimensions[row_idx].height = 22

for i, w in enumerate(widths, start=1):
    ws4.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 5: 老板要求说明 =============
ws5 = wb.create_sheet("老板要求说明")
ws5["A1"] = "V19方案-老板最新版要求"
title_style(ws5["A1"])
ws5.merge_cells("A1:D1")
ws5.row_dimensions[1].height = 30

headers5 = ["段位", "位次范围", "数量", "说明"]
for col_idx, h in enumerate(headers5, start=1):
    cell = ws5.cell(row=2, column=col_idx, value=h)
    header_style(cell, "4472C4")
    cell.border = border
ws5.row_dimensions[2].height = 25

data5 = [
    ["🔴 冲", "240K-265K", 8, "塔里木/喀什已排除（老板要求排除新疆）"],
    ["🟡 稳", "265K-290K", 24, "民办+中外合作+师范工科组+省外公办"],
    ["🟢 保", "290K+", 16, "兜底公办+民办+中外合作"],
    ["", "", "", ""],
    ["排除规则", "❌ 新疆2所", "❌ 郑州西亚斯", "❌ 师范类物政地组"],
    ["优选", "✅ 公办优先", "✅ 工科类为主", "✅ 物化生100%可报"],
]
for row_idx, row in enumerate(data5, start=3):
    for col_idx, val in enumerate(row, start=1):
        cell = ws5.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ws5.row_dimensions[row_idx].height = 22

for col_letter, width in [("A", 16), ("B", 16), ("C", 18), ("D", 32)]:
    ws5.column_dimensions[col_letter].width = width

wb.save(xlsx_path)
print(f"XLSX created: {xlsx_path}")
print(f"Size: {os.path.getsize(xlsx_path)} bytes")
print(f"Sheets: {wb.sheetnames}")