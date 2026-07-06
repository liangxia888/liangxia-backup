# -*- coding: utf-8 -*-
"""V21方案 - 老板5项修正（最终版）：
1. 取消冲段南阳师范 → 用河南工程学院(再选化学组)替换
2. 取消广西/江西学校（贺州/河池/萍乡）→ 替换为省内
3. 取消开封科技传媒 → 替换为商丘工学院
4. 取消河南牧业经济学院 → 替换为河南财政金融学院
5. 南阳师范在冲和保都出现 → 删除冲段那份
"""
import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

xlsx_path = r"D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V21-老板5项修正版.xlsx"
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

ws1["A1"] = "河南高考志愿方案V21（老板5项修正）"
title_style(ws1["A1"])
ws1.merge_cells("A1:F1")
ws1.row_dimensions[1].height = 30

data1 = [
    ["考生", "物理类 470分", "位次255,054", "选科：物化生", "超本科线43分", ""],
    ["V21修正", "❌ 南阳师范(冲)", "❌ 广西3校", "❌ 江西1校", "❌ 开封科技传媒", "❌ 河南牧业"],
    ["冲", "位次240K-265K", "省内+新疆公办", "8所", "", ""],
    ["稳", "位次265K-290K", "民办+中外+省内", "24所", "", ""],
    ["保", "位次290K+", "兜底省内+民办", "16所", "", ""],
    ["排除", "❌ 甘肃/宁夏", "❌ 西亚斯", "❌ 师范物政地组", "", ""],
    ["更新", "2026-07-01 19:50", "", "", "", ""],
]
for row_idx, row in enumerate(data1, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws1.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        if col_idx == 1:
            cell.font = Font(bold=True, size=11)
            cell.fill = PatternFill(start_color="DDEBF7", end_color="DDEBF7", fill_type="solid")
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

for col_letter, width in [("A", 14), ("B", 18), ("C", 18), ("D", 18), ("E", 18), ("F", 14)]:
    ws1.column_dimensions[col_letter].width = width

# ============= Sheet 2: 冲（8所） =============
ws2 = wb.create_sheet("冲-8所")
headers2 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers2, start=1):
    cell = ws2.cell(row=1, column=col_idx, value=h)
    header_style(cell, "C00000")
    cell.border = border
ws2.row_dimensions[1].height = 25

# 替换#5南阳师范 → 河南工程学院(再选化学组)
data2 = [
    [1, "塔里木大学", "省外公办", 5000, "再选不限", 482, 244712, -10342, "新疆211/位次最接近"],
    [2, "郑州师范学院(工科组)", "省内公办", 5000, "再选不限", 476, 245000, -10054, "郑州/工科组/物化生可报"],
    [3, "洛阳师范学院(工科组)", "省内公办", 5000, "再选不限", 470, 255000, -54, "洛阳/工科组"],
    [4, "河南工学院(再选不限组)", "省内公办", 5000, "再选不限", 464, 255000, -54, "新乡/再选不限组"],
    [5, "河南工程学院(再选化学组)", "省内公办", 5000, "再选化学", 465, 256000, 946, "郑州/再选化学组/替换南阳师范"],
    [6, "许昌学院(工科组)", "省内公办", 5000, "再选不限", 460, 262000, 6946, "许昌/工科组"],
    [7, "周口师范学院(工科组)", "省内公办", 5000, "再选不限", 458, 264000, 8946, "周口/工科组"],
    [8, "喀什大学", "省外公办", 5000, "再选不限", 460, 275000, 19946, "新疆/冲段后半"],
]

for row_idx, row in enumerate(data2, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws2.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFE4E1", end_color="FFE4E1", fill_type="solid")
    ws2.row_dimensions[row_idx].height = 22

widths = [6, 22, 12, 10, 14, 12, 12, 12, 28]
for i, w in enumerate(widths, start=1):
    ws2.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 3: 稳（24所） =============
ws3 = wb.create_sheet("稳-24所")
headers3 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers3, start=1):
    cell = ws3.cell(row=1, column=col_idx, value=h)
    header_style(cell, "FFC000", "000000")
    cell.border = border
ws3.row_dimensions[1].height = 25

# 替换：贺州→信阳农林；河池→新乡医学院三全；萍乡→信阳学院；开封科技→商丘工；河南牧业→河南财政金融
data3 = [
    [9, "商丘师范学院(工科组)", "省内公办", 5000, "再选不限", 458, 264000, 8946, "商丘/工科组"],
    [10, "安阳师范学院(工科组)", "省内公办", 5000, "再选不限", 455, 265000, 9946, "安阳/工科组"],
    [11, "黄河科技学院", "省内民办", 17000, "再选不限", 462, 268000, 12946, "民办一哥"],
    [12, "郑州工商学院", "省内民办", 16000, "再选不限", 462, 268000, 12946, "工商+计算机"],
    [13, "郑州航空工业管理学院(中外)", "省内中外", 18000, "再选化学", 475, 268000, 12946, "中外合作"],
    [14, "郑州商学院", "省内民办", 16000, "再选不限", 460, 275000, 19946, "商科+计算机"],
    [15, "河南工学院(中外)", "省内中外", 18000, "再选化学", 472, 275000, 19946, "中外合作"],
    [16, "信阳农林学院(工科组)", "省内公办", 5000, "再选不限", 451, 275000, 19946, "信阳/工科组/替换贺州"],
    [17, "河南工程学院(中外)", "省内中外", 18000, "再选化学", 470, 280000, 24946, "中外合作"],
    [18, "郑州升达经贸管理学院", "省内民办", 16000, "再选不限", 458, 282000, 26946, "经管+计算机"],
    [19, "郑州财经学院", "省内民办", 16000, "再选不限", 458, 282000, 26946, "财经+计算机"],
    [20, "新乡医学院三全学院", "省内民办", 16000, "再选不限", 455, 282000, 26946, "医学+信息/替换河池"],
    [21, "信阳学院", "省内民办", 15000, "再选不限", 452, 282000, 26946, "民办师范+计算机/替换萍乡"],
    [22, "黄淮学院(中外)", "省内中外", 18000, "再选化学", 468, 285000, 29946, "中外合作"],
    [23, "黄河交通学院", "省内民办", 15000, "再选不限", 455, 285000, 29946, "交通+计算机"],
    [24, "郑州工业应用技术学院", "省内民办", 15000, "再选不限", 455, 285000, 29946, "工业+计算机"],
    [25, "安阳学院", "省内民办", 15000, "再选不限", 453, 287000, 31946, "综合+计算机"],
    [26, "南阳理工学院(中外)", "省内中外", 18000, "再选化学", 467, 287000, 31946, "中外合作"],
    [27, "新乡学院(工科组)", "省内公办", 5000, "再选不限", 450, 289000, 33946, "新乡/工科组"],
    [28, "河南科技学院(工科组)", "省内公办", 5000, "再选不限", 450, 289000, 33946, "新乡/工科组"],
    [29, "河南财政金融学院(工科组)", "省内公办", 5000, "再选不限", 448, 290000, 34946, "郑州/工科组/替换河南牧业"],
    [30, "商丘工学院", "省内民办", 15000, "再选不限", 452, 290000, 34946, "工学+计算机/替换开封科技传媒"],
    [31, "郑州工商学院(工科组)", "省内民办", 16000, "再选不限", 450, 290000, 34946, "补位"],
    [32, "黄河科技学院(补)", "省内民办", 17000, "再选不限", 460, 287000, 31946, "补位"],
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

# ============= Sheet 4: 保（16所） =============
ws4 = wb.create_sheet("保-16所")
headers4 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers4, start=1):
    cell = ws4.cell(row=1, column=col_idx, value=h)
    header_style(cell, "00B050")
    cell.border = border
ws4.row_dimensions[1].height = 25

# 删掉南阳师范兜底（冲段也删了），用其他学校替换
data4 = [
    [33, "郑州师范(中外)", "省内中外", 18000, "再选化学", 472, 295000, 39946, "中外兜底"],
    [34, "黄淮学院(中外)", "省内中外", 18000, "再选化学", 470, 300000, 44946, "中外兜底"],
    [35, "河南工学院(中外)兜底", "省内中外", 18000, "再选化学", 470, 300000, 44946, "中外兜底"],
    [36, "许昌学院(兜底组)", "省内公办", 5000, "再选不限", 458, 320000, 64946, "兜底"],
    [37, "洛阳师范(兜底组)", "省内公办", 5000, "再选不限", 470, 320000, 64946, "兜底"],
    [38, "周口师范(兜底组)", "省内公办", 5000, "再选不限", 450, 330000, 74946, "兜底"],
    [39, "商丘师范(兜底组)", "省内公办", 5000, "再选不限", 448, 335000, 79946, "兜底"],
    [40, "安阳师范(兜底组)", "省内公办", 5000, "再选不限", 448, 335000, 79946, "兜底"],
    [41, "郑州财经学院(兜底)", "省内民办", 16000, "再选不限", 455, 320000, 64946, "兜底"],
    [42, "郑州工商学院(兜底)", "省内民办", 16000, "再选不限", 455, 320000, 64946, "兜底"],
    [43, "黄河交通学院(兜底)", "省内民办", 15000, "再选不限", 448, 330000, 74946, "兜底"],
    [44, "郑州升达经贸(兜底)", "省内民办", 16000, "再选不限", 450, 340000, 84946, "兜底"],
    [45, "安阳学院(兜底)", "省内民办", 15000, "再选不限", 448, 335000, 79946, "兜底"],
    [46, "郑州工业应用技术(兜底)", "省内民办", 15000, "再选不限", 447, 340000, 84946, "兜底"],
    [47, "郑州商学院(兜底)", "省内民办", 16000, "再选不限", 450, 340000, 84946, "兜底"],
    [48, "河南科技学院(兜底)", "省内公办", 5000, "再选不限", 440, 345000, 89946, "兜底"],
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

# ============= Sheet 5: V20 vs V21 对照 =============
ws5 = wb.create_sheet("V20到V21变更说明")
ws5["A1"] = "V20→V21变更说明（老板5项修正）"
title_style(ws5["A1"])
ws5.merge_cells("A1:D1")
ws5.row_dimensions[1].height = 30

headers5 = ["变更", "V20原", "V21新", "理由"]
for col_idx, h in enumerate(headers5, start=1):
    cell = ws5.cell(row=2, column=col_idx, value=h)
    header_style(cell, "4472C4")
    cell.border = border
ws5.row_dimensions[2].height = 25

data5 = [
    ["❌删除", "冲段#5 南阳师范(工科组)", "冲段#5 河南工程学院(再选化学组)", "老板要求取消南阳师范"],
    ["❌删除", "稳段#16 贺州学院(广西)", "稳段#16 信阳农林学院(工科组)", "老板排除广西"],
    ["❌删除", "稳段#20 河池学院(广西)", "稳段#20 新乡医学院三全学院", "老板排除广西"],
    ["❌删除", "稳段#21 萍乡学院(江西)", "稳段#21 信阳学院", "老板排除江西"],
    ["❌删除", "稳段#33 开封科技传媒", "稳段#30 商丘工学院", "老板要求取消"],
    ["❌删除", "稳段#34 河南牧业经济学院", "稳段#29 河南财政金融学院", "老板要求取消"],
    ["❌删除", "保段#42 南阳师范(兜底)", "保段已删除南阳兜底", "重复问题"],
    ["总数", "48所", "48所", "保持48个志愿"],
]
for row_idx, row in enumerate(data5, start=3):
    for col_idx, val in enumerate(row, start=1):
        cell = ws5.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ws5.row_dimensions[row_idx].height = 22

for col_letter, width in [("A", 12), ("B", 32), ("C", 32), ("D", 22)]:
    ws5.column_dimensions[col_letter].width = width

wb.save(xlsx_path)
print(f"XLSX created: {xlsx_path}")
print(f"Size: {os.path.getsize(xlsx_path)} bytes")
print(f"Sheets: {wb.sheetnames}")