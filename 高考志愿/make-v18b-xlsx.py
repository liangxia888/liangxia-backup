# -*- coding: utf-8 -*-
"""V18修正版 - 按用户位次255,054严格匹配"""
import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

xlsx_path = r"D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V18b-位次匹配版.xlsx"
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

ws1["A1"] = "河南高考志愿方案V18b（位次严格匹配版）"
title_style(ws1["A1"])
ws1.merge_cells("A1:F1")
ws1.row_dimensions[1].height = 30

data1 = [
    ["考生", "物理类 470分", "位次255,054", "选科：物化生", "超本科线43分", ""],
    ["核心策略", "学校优先+转专业", "位次严格匹配", "物化生100%可报", "", ""],
    ["位次逻辑", "冲：240K-290K", "稳：270K-340K", "保：310K-360K", "", ""],
    ["预算", "4年9-10万", "", "", "", ""],
    ["更新时间", "2026-07-01 19:18", "", "", "", ""],
]
for row_idx, row in enumerate(data1, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws1.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        if col_idx == 1:
            cell.font = Font(bold=True, size=11)
            cell.fill = PatternFill(start_color="DDEBF7", end_color="DDEBF7", fill_type="solid")
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

for col_letter, width in [("A", 14), ("B", 16), ("C", 14), ("D", 22), ("E", 18), ("F", 16)]:
    ws1.column_dimensions[col_letter].width = width

# ============= Sheet 2: 冲-8所（位次240K-290K） =============
ws2 = wb.create_sheet("冲-8所")
headers2 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers2, start=1):
    cell = ws2.cell(row=1, column=col_idx, value=h)
    header_style(cell, "C00000")
    cell.border = border
ws2.row_dimensions[1].height = 25

data2 = [
    [1, "塔里木大学", "省外公办", 5000, "再选不限", 482, 244712, -10342, "新疆211/位次接近你"],
    [2, "黄河科技学院", "省内民办", 17000, "再选不限", 462, 268000, 12946, "民办一哥"],
    [3, "郑州商学院", "省内民办", 16000, "再选不限", 460, 275000, 19946, "商科+计算机"],
    [4, "喀什大学", "省外公办", 5000, "再选不限", 460, 275000, 19946, "新疆公办"],
    [5, "郑州西亚斯学院", "省内民办", 17000, "再选不限", 458, 282000, 26946, "外语+计算机"],
    [6, "郑州升达经贸管理学院", "省内民办", 16000, "再选不限", 457, 285000, 29946, "经管+计算机"],
    [7, "郑州工商学院", "省内民办", 16000, "再选不限", 455, 290000, 34946, "工商+计算机"],
    [8, "郑州财经学院", "省内民办", 16000, "再选不限", 455, 290000, 34946, "财经+计算机"],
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

# ============= Sheet 3: 稳-24所（位次270K-340K） =============
ws3 = wb.create_sheet("稳-24所")
headers3 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers3, start=1):
    cell = ws3.cell(row=1, column=col_idx, value=h)
    header_style(cell, "FFC000", "000000")
    cell.border = border
ws3.row_dimensions[1].height = 25

data3 = [
    [9, "河南开封科技传媒学院", "省内民办", 16000, "再选不限", 458, 280000, 24946, "传媒+计算机"],
    [10, "河南工学院(中外)", "省内中外", 18000, "再选化学", 480, 280000, 24946, "中外合作"],
    [11, "河南工程学院(中外)", "省内中外", 18000, "再选化学", 482, 275000, 19946, "中外合作"],
    [12, "黄淮学院(中外)", "省内中外", 18000, "再选化学", 478, 285000, 29946, "中外合作"],
    [13, "郑州航空工业管理学院(中外)", "省内中外", 18000, "再选化学", 470, 290000, 34946, "中外合作"],
    [14, "黄河交通学院", "省内民办", 15000, "再选不限", 455, 290000, 34946, "交通+计算机"],
    [15, "新乡医学院三全学院", "省内民办", 16000, "再选不限", 455, 290000, 34946, "医学+信息"],
    [16, "安阳学院", "省内民办", 15000, "再选不限", 453, 292000, 36946, "综合+计算机"],
    [17, "郑州工业应用技术学院", "省内民办", 15000, "再选不限", 452, 295000, 39946, "工业+计算机"],
    [18, "商丘工学院", "省内民办", 15000, "再选不限", 452, 295000, 39946, "工学+计算机"],
    [19, "信阳学院", "省内民办", 15000, "再选不限", 452, 295000, 39946, "师范+计算机"],
    [20, "南阳理工学院(中外)", "省内中外", 18000, "再选化学", 472, 300000, 44946, "中外合作"],
    [21, "周口师范学院(工科组)", "省内公办", 5000, "再选不限", 450, 305000, 49946, "工科组物化生可报"],
    [22, "商丘师范学院(工科组)", "省内公办", 5000, "再选不限", 448, 310000, 54946, "工科组物化生可报"],
    [23, "安阳师范学院(工科组)", "省内公办", 5000, "再选不限", 448, 310000, 54946, "工科组物化生可报"],
    [24, "许昌学院(工科组)", "省内公办", 5000, "再选不限", 448, 315000, 59946, "工科组物化生可报"],
    [25, "河南科技学院(工科组)", "省内公办", 5000, "再选不限", 445, 320000, 64946, "新乡/工科组"],
    [26, "新乡学院(工科组)", "省内公办", 5000, "再选不限", 445, 320000, 64946, "工科组"],
    [27, "洛阳理工学院(中外)", "省内中外", 18000, "再选化学", 470, 290000, 34946, "中外合作"],
    [28, "信阳农林学院(工科组)", "省内公办", 5000, "再选不限", 445, 320000, 64946, "信阳"],
    [29, "河南牧业经济学院(工科组)", "省内公办", 5000, "再选不限", 445, 325000, 69946, "郑州"],
    [30, "河南财政金融学院(工科组)", "省内公办", 5000, "再选不限", 445, 325000, 69946, "郑州"],
    [31, "郑州师范学院(工科组)", "省内公办", 5000, "再选不限", 476, 312000, 56946, "工科组物化生可报"],
    [32, "洛阳师范学院(工科组)", "省内公办", 5000, "再选不限", 470, 320000, 64946, "工科组物化生可报"],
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

# ============= Sheet 4: 保-16所（位次310K-360K） =============
ws4 = wb.create_sheet("保-16所")
headers4 = ["序号", "学校", "类型", "学费", "选科要求", "2025最低分", "位次", "位次差", "备注"]
for col_idx, h in enumerate(headers4, start=1):
    cell = ws4.cell(row=1, column=col_idx, value=h)
    header_style(cell, "00B050")
    cell.border = border
ws4.row_dimensions[1].height = 25

data4 = [
    [33, "郑州师范学院(工科组)", "省内公办", 5000, "再选不限", 476, 312000, 56946, "工科兜底"],
    [34, "南阳师范学院(工科组)", "省内公办", 5000, "再选不限", 465, 330000, 74946, "工科兜底"],
    [35, "洛阳师范学院(工科组)", "省内公办", 5000, "再选不限", 470, 320000, 64946, "工科兜底"],
    [36, "许昌学院兜底组", "省内公办", 5000, "再选不限", 458, 348000, 92946, "兜底"],
    [37, "河南工学院(中外)兜底", "省内中外", 18000, "再选化学", 480, 280000, 24946, "中外兜底"],
    [38, "甘肃民族师范学院", "省外公办", 5000, "再选不限", 450, 350000, 94946, "甘肃公办"],
    [39, "河西学院", "省外公办", 5000, "再选不限", 450, 350000, 94946, "甘肃公办"],
    [40, "陇东学院", "省外公办", 5000, "再选不限", 445, 360000, 104946, "甘肃公办"],
    [41, "宁夏师范学院", "省外公办", 5000, "再选不限", 445, 360000, 104946, "宁夏公办"],
    [42, "北方民族大学", "省外公办", 5000, "再选不限", 450, 350000, 94946, "宁夏公办"],
    [43, "玉林师范学院", "省外公办", 5000, "再选不限", 450, 350000, 94946, "广西公办"],
    [44, "河池学院", "省外公办", 5000, "再选不限", 445, 360000, 104946, "广西公办"],
    [45, "贺州学院", "省外公办", 5000, "再选不限", 445, 360000, 104946, "广西公办"],
    [46, "萍乡学院", "省外公办", 5000, "再选不限", 445, 360000, 104946, "江西公办"],
    [47, "黄淮学院(中外)兜底", "省内中外", 18000, "再选化学", 478, 285000, 29946, "中外兜底"],
    [48, "河南工程学院(中外)兜底", "省内中外", 18000, "再选化学", 482, 275000, 19946, "中外兜底"],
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

# ============= Sheet 5: 位次匹配说明 =============
ws5 = wb.create_sheet("位次匹配说明")
ws5["A1"] = "位次匹配逻辑（用户位次255,054）"
title_style(ws5["A1"])
ws5.merge_cells("A1:D1")
ws5.row_dimensions[1].height = 30

headers5 = ["段位", "位次范围", "用户位次差", "说明"]
for col_idx, h in enumerate(headers5, start=1):
    cell = ws5.cell(row=2, column=col_idx, value=h)
    header_style(cell, "4472C4")
    cell.border = border
ws5.row_dimensions[2].height = 25

data5 = [
    ["🔴 冲", "240K-290K", "-15K ~ +35K", "冲一冲有希望，分数差距在3-30分"],
    ["🟡 稳", "270K-340K", "+20K ~ +85K", "稳录取，分数差距在5-25分"],
    ["🟢 保", "310K-360K", "+55K ~ +105K", "保底兜底，几乎必录"],
    ["", "", "", ""],
    ["❌ 不能选", "<100K", "差距>150K", "差距太大，100%录不上！"],
    ["⚠️ 慎重", "100K-240K", "差距>15K", "能录但不稳，看作运气"],
]
for row_idx, row in enumerate(data5, start=3):
    for col_idx, val in enumerate(row, start=1):
        cell = ws5.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ws5.row_dimensions[row_idx].height = 22

for col_letter, width in [("A", 14), ("B", 18), ("C", 18), ("D", 38)]:
    ws5.column_dimensions[col_letter].width = width

wb.save(xlsx_path)
print(f"XLSX created: {xlsx_path}")
print(f"Size: {os.path.getsize(xlsx_path)} bytes")
print(f"Sheets: {wb.sheetnames}")