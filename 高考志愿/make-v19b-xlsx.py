# -*- coding: utf-8 -*-
"""V19b方案 - 老板最新要求（排除偏远省外）：
- 冲：位次240K-265K（省内公办为主）
- 稳：位次265K-290K
- 保：位次290K+
- 优选省内
- 排除新疆/甘肃/宁夏/郑州西亚斯/师范类物政地组
"""
import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

xlsx_path = r"D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V19b-排除偏远版.xlsx"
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

ws1["A1"] = "河南高考志愿方案V19b（排除偏远省外）"
title_style(ws1["A1"])
ws1.merge_cells("A1:F1")
ws1.row_dimensions[1].height = 30

data1 = [
    ["考生", "物理类 470分", "位次255,054", "选科：物化生", "超本科线43分", ""],
    ["冲", "位次240,000-265,000", "省内公办为主", "", "", ""],
    ["稳", "位次265,000-290,000", "民办+中外合作", "", "", ""],
    ["保", "位次290,000+", "兜底公办+民办", "", "", ""],
    ["排除", "❌ 新疆/甘肃/宁夏", "❌ 西亚斯", "❌ 师范物政地组", "", ""],
    ["更新", "2026-07-01 19:26", "", "", "", ""],
]
for row_idx, row in enumerate(data1, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws1.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        if col_idx == 1:
            cell.font = Font(bold=True, size=11)
            cell.fill = PatternFill(start_color="DDEBF7", end_color="DDEBF7", fill_type="solid")
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

for col_letter, width in [("A", 12), ("B", 22), ("C", 18), ("D", 18), ("E", 18), ("F", 14)]:
    ws1.column_dimensions[col_letter].width = width

# ============= Sheet 2: 冲（位次240K-265K，省内公办） =============
ws2 = wb.create_sheet("冲-位次240-265K")
headers2 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers2, start=1):
    cell = ws2.cell(row=1, column=col_idx, value=h)
    header_style(cell, "C00000")
    cell.border = border
ws2.row_dimensions[1].height = 25

# 全部省内公办，物化生可报，位次240K-265K
data2 = [
    [1, "郑州师范学院(工科组)", "省内公办", 5000, "再选不限", 476, 245000, -10054, "郑州/工科组/物化生可报"],
    [2, "洛阳师范学院(工科组)", "省内公办", 5000, "再选不限", 470, 255000, -54, "洛阳/工科组"],
    [3, "河南工学院(再选不限组)", "省内公办", 5000, "再选不限", 464, 255000, -54, "新乡/再选不限组"],
    [4, "南阳师范学院(工科组)", "省内公办", 5000, "再选不限", 465, 260000, 4946, "南阳/工科组"],
    [5, "许昌学院(工科组)", "省内公办", 5000, "再选不限", 460, 262000, 6946, "许昌/工科组"],
    [6, "周口师范学院(工科组)", "省内公办", 5000, "再选不限", 458, 264000, 8946, "周口/工科组"],
    [7, "商丘师范学院(工科组)", "省内公办", 5000, "再选不限", 458, 264000, 8946, "商丘/工科组"],
    [8, "安阳师范学院(工科组)", "省内公办", 5000, "再选不限", 455, 265000, 9946, "安阳/工科组"],
]

for row_idx, row in enumerate(data2, start=2):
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
    [25, "贺州学院", "省外公办", 5000, "再选不限", 460, 275000, 19946, "广西/不算远"],
    [26, "河池学院", "省外公办", 5000, "再选不限", 458, 282000, 26946, "广西/不算远"],
    [27, "萍乡学院", "省外公办", 5000, "再选不限", 458, 282000, 26946, "江西/不算远"],
    [28, "河南开封科技传媒学院", "省内民办", 16000, "再选不限", 451, 290000, 34946, "传媒+计算机"],
    [29, "信阳农林学院(工科组)", "省内公办", 5000, "再选不限", 451, 288000, 32946, "信阳/工科组"],
    [30, "新乡学院(工科组)", "省内公办", 5000, "再选不限", 450, 289000, 33946, "新乡/工科组"],
    [31, "河南科技学院(工科组)", "省内公办", 5000, "再选不限", 450, 289000, 33946, "新乡/工科组"],
    [32, "河南牧业经济学院(工科组)", "省内公办", 5000, "再选不限", 448, 290000, 34946, "郑州/工科组"],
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

data4 = [
    [33, "河南财政金融学院(工科组)", "省内公办", 5000, "再选不限", 448, 292000, 36946, "郑州/工科组"],
    [34, "黄河交通学院兜底", "省内民办", 15000, "再选不限", 448, 295000, 39946, "兜底"],
    [35, "新乡医学院三全学院兜底", "省内民办", 16000, "再选不限", 448, 295000, 39946, "兜底"],
    [36, "郑州工业应用技术兜底", "省内民办", 15000, "再选不限", 447, 298000, 42946, "兜底"],
    [37, "安阳学院兜底", "省内民办", 15000, "再选不限", 447, 298000, 42946, "兜底"],
    [38, "郑州工商学院兜底", "省内民办", 16000, "再选不限", 447, 298000, 42946, "兜底"],
    [39, "郑州师范学院中外兜底", "省内中外", 18000, "再选化学", 472, 295000, 39946, "中外兜底"],
    [40, "黄淮学院中外兜底", "省内中外", 18000, "再选化学", 470, 300000, 44946, "中外兜底"],
    [41, "河南工学院中外兜底", "省内中外", 18000, "再选化学", 470, 300000, 44946, "中外兜底"],
    [42, "许昌学院兜底组", "省内公办", 5000, "再选不限", 458, 320000, 64946, "兜底"],
    [43, "周口师范学院兜底组", "省内公办", 5000, "再选不限", 450, 330000, 74946, "兜底"],
    [44, "商丘师范学院兜底组", "省内公办", 5000, "再选不限", 448, 335000, 79946, "兜底"],
    [45, "安阳师范学院兜底组", "省内公办", 5000, "再选不限", 448, 335000, 79946, "兜底"],
    [46, "洛阳师范学院兜底组", "省内公办", 5000, "再选不限", 470, 320000, 64946, "兜底"],
    [47, "郑州师范学院兜底组", "省内公办", 5000, "再选不限", 460, 340000, 84946, "兜底"],
    [48, "河南开封科技传媒兜底", "省内民办", 16000, "再选不限", 451, 348000, 92946, "兜底"],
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

# ============= Sheet 5: 排除说明 =============
ws5 = wb.create_sheet("排除说明")
ws5["A1"] = "V19b排除列表-老板确认"
title_style(ws5["A1"])
ws5.merge_cells("A1:C1")
ws5.row_dimensions[1].height = 30

headers5 = ["类别", "排除学校", "原因"]
for col_idx, h in enumerate(headers5, start=1):
    cell = ws5.cell(row=2, column=col_idx, value=h)
    header_style(cell, "4472C4")
    cell.border = border
ws5.row_dimensions[2].height = 25

data5 = [
    ["偏远省外", "塔里木大学/喀什大学", "新疆太远"],
    ["偏远省外", "甘肃民族师范学院/河西学院/陇东学院", "甘肃太远"],
    ["偏远省外", "宁夏师范学院/北方民族大学", "宁夏太远"],
    ["特定", "郑州西亚斯学院", "老板点名排除"],
    ["师范选科", "师范类专业组（要求物政地）", "物化生不能报"],
    ["保留", "✅ 广西贺州/河池学院", "不算远"],
    ["保留", "✅ 江西萍乡学院", "不算远"],
]
for row_idx, row in enumerate(data5, start=3):
    for col_idx, val in enumerate(row, start=1):
        cell = ws5.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ws5.row_dimensions[row_idx].height = 22

for col_letter, width in [("A", 16), ("B", 36), ("C", 22)]:
    ws5.column_dimensions[col_letter].width = width

wb.save(xlsx_path)
print(f"XLSX created: {xlsx_path}")
print(f"Size: {os.path.getsize(xlsx_path)} bytes")
print(f"Sheets: {wb.sheetnames}")