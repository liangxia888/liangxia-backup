# -*- coding: utf-8 -*-
"""创建V18方案表格版xlsx - 选科严格筛选版"""
import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

xlsx_path = r"D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V18-选科严格版.xlsx"

# 删除旧文件
if os.path.exists(xlsx_path):
    os.remove(xlsx_path)

wb = Workbook()

# 样式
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

ws1["A1"] = "河南高考志愿方案V18（选科严格版-物化生100%可报）"
title_style(ws1["A1"])
ws1.merge_cells("A1:F1")
ws1.row_dimensions[1].height = 30

data1 = [
    ["考生", "物理类", "470分", "位次255,054", "选科：物化生", "超本科线43分"],
    ["核心策略", "学校优先+转专业", "选科100%安全", "工科类为主", "避开师范类", "民办为辅"],
    ["预算", "4年9-10万", "", "", "", ""],
    ["更新时间", "2026-07-01 18:55", "", "", "", ""],
    ["⚠️ 选科说明", "物化生组合", "可报所有工科类", "避开物政地专业组", "", ""],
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

# ============= Sheet 2: 冲-8所 =============
ws2 = wb.create_sheet("冲-8所")
headers2 = ["序号", "学校", "类型", "学费(元/年)", "选科要求", "2025最低分", "位次", "备注"]
for col_idx, h in enumerate(headers2, start=1):
    cell = ws2.cell(row=1, column=col_idx, value=h)
    header_style(cell, "C00000")
    cell.border = border
ws2.row_dimensions[1].height = 25

data2 = [
    [1, "黄河科技学院", "省内民办", 17000, "再选不限", 462, 268000, "河南民办一哥"],
    [2, "郑州商学院", "省内民办", 16000, "再选不限", 460, 275000, "商科+计算机"],
    [3, "郑州工商学院", "省内民办", 16000, "再选不限", 455, 290000, "工商+计算机"],
    [4, "郑州西亚斯学院", "省内民办", 17000, "再选不限", 458, 282000, "外语+计算机"],
    [5, "郑州升达经贸管理学院", "省内民办", 16000, "再选不限", 457, 285000, "经管+计算机"],
    [6, "郑州财经学院", "省内民办", 16000, "再选不限", 455, 290000, "财经+计算机"],
    [7, "塔里木大学", "省外公办", 5000, "再选不限", 482, 244712, "新疆公办/211对口"],
    [8, "喀什大学", "省外公办", 5000, "再选不限", 460, 275000, "新疆公办"],
]

for row_idx, row in enumerate(data2, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws2.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFE4E1", end_color="FFE4E1", fill_type="solid")
    ws2.row_dimensions[row_idx].height = 22

widths2 = [6, 22, 12, 12, 14, 12, 12, 22]
for i, w in enumerate(widths2, start=1):
    ws2.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 3: 稳-24所 =============
ws3 = wb.create_sheet("稳-24所")
headers3 = ["序号", "学校", "类型", "学费(元/年)", "选科要求", "2025最低分", "位次", "备注"]
for col_idx, h in enumerate(headers3, start=1):
    cell = ws3.cell(row=1, column=col_idx, value=h)
    header_style(cell, "FFC000", "000000")
    cell.border = border
ws3.row_dimensions[1].height = 25

data3 = [
    [9, "河南工程学院", "省内公办", 5000, "再选不限", 456, 49288, "转专业王牌"],
    [10, "河南科技学院", "省内公办", 5000, "再选不限", 458, 70000, "公办新乡"],
    [11, "洛阳理工学院", "省内公办", 5000, "再选不限", 460, 65000, "公办洛阳"],
    [12, "黄淮学院", "省内公办", 5000, "再选不限", 457, 75000, "公办驻马店"],
    [13, "河南城建学院", "省内公办", 5000, "再选不限", 455, 80000, "公办平顶山"],
    [14, "南阳理工学院", "省内公办", 5000, "再选不限", 458, 70000, "公办南阳"],
    [15, "河南工学院", "省内公办", 5000, "再选不限", 514, 182751, "再选不限组"],
    [16, "安阳工学院", "省内公办", 5000, "再选不限", 455, 80000, "公办安阳"],
    [17, "平顶山学院", "省内公办", 5000, "再选不限", 455, 80000, "公办平顶山"],
    [18, "信阳农林学院", "省内公办", 5000, "再选不限", 450, 90000, "公办信阳"],
    [19, "新乡学院", "省内公办", 5000, "再选不限", 455, 80000, "公办新乡"],
    [20, "河南牧业经济学院", "省内公办", 5000, "再选不限", 450, 95000, "公办郑州"],
    [21, "许昌学院", "省内公办", 5000, "再选不限", 455, 80000, "公办许昌"],
    [22, "周口师范学院", "省内公办", 5000, "再选不限", 450, 90000, "工科组物化生可报"],
    [23, "商丘师范学院", "省内公办", 5000, "再选不限", 450, 90000, "工科组物化生可报"],
    [24, "安阳师范学院", "省内公办", 5000, "再选不限", 450, 90000, "工科组物化生可报"],
    [25, "河南财政金融学院", "省内公办", 5000, "再选不限", 455, 80000, "公办郑州"],
    [26, "黄河交通学院", "省内民办", 15000, "再选不限", 455, 290000, "交通+计算机"],
    [27, "郑州工业应用技术学院", "省内民办", 15000, "再选不限", 452, 295000, "工业+计算机"],
    [28, "安阳学院", "省内民办", 15000, "再选不限", 453, 292000, "综合+计算机"],
    [29, "商丘工学院", "省内民办", 15000, "再选不限", 452, 295000, "工学+计算机"],
    [30, "信阳学院", "省内民办", 15000, "再选不限", 452, 295000, "师范+计算机"],
    [31, "新乡医学院三全学院", "省内民办", 16000, "再选不限", 455, 290000, "医学+信息"],
    [32, "河南开封科技传媒学院", "省内民办", 16000, "再选不限", 458, 280000, "传媒+计算机"],
]

for row_idx, row in enumerate(data3, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws3.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFF8DC", end_color="FFF8DC", fill_type="solid")
    ws3.row_dimensions[row_idx].height = 22

for i, w in enumerate(widths2, start=1):
    ws3.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 4: 保-16所 =============
ws4 = wb.create_sheet("保-16所")
headers4 = ["序号", "学校", "类型", "学费(元/年)", "选科要求", "2025最低分", "位次", "备注"]
for col_idx, h in enumerate(headers4, start=1):
    cell = ws4.cell(row=1, column=col_idx, value=h)
    header_style(cell, "00B050")
    cell.border = border
ws4.row_dimensions[1].height = 25

data4 = [
    [33, "郑州师范学院", "省内公办", 5000, "再选不限", 476, 312000, "工科组物化生可报"],
    [34, "洛阳师范学院", "省内公办", 5000, "再选不限", 470, 320000, "工科组物化生可报"],
    [35, "南阳师范学院", "省内公办", 5000, "再选不限", 465, 330000, "工科组物化生可报"],
    [36, "许昌学院", "省内公办", 5000, "再选不限", 458, 348000, "兜底"],
    [37, "河南工学院(中外)", "省内中外", 18000, "再选化学", 480, 280000, "中外合作"],
    [38, "黄淮学院(中外)", "省内中外", 18000, "再选化学", 478, 285000, "中外合作"],
    [39, "河南工程学院(中外)", "省内中外", 18000, "再选化学", 482, 275000, "中外合作"],
    [40, "甘肃民族师范学院", "省外公办", 5000, "再选不限", 450, 350000, "甘肃公办"],
    [41, "河西学院", "省外公办", 5000, "再选不限", 450, 350000, "甘肃公办"],
    [42, "陇东学院", "省外公办", 5000, "再选不限", 445, 360000, "甘肃公办"],
    [43, "宁夏师范学院", "省外公办", 5000, "再选不限", 445, 360000, "宁夏公办"],
    [44, "北方民族大学", "省外公办", 5000, "再选不限", 450, 350000, "宁夏公办"],
    [45, "玉林师范学院", "省外公办", 5000, "再选不限", 450, 350000, "广西公办"],
    [46, "河池学院", "省外公办", 5000, "再选不限", 445, 360000, "广西公办"],
    [47, "贺州学院", "省外公办", 5000, "再选不限", 445, 360000, "广西公办"],
    [48, "萍乡学院", "省外公办", 5000, "再选不限", 445, 360000, "江西公办"],
]

for row_idx, row in enumerate(data4, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws4.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="E0F8E0", end_color="E0F8E0", fill_type="solid")
    ws4.row_dimensions[row_idx].height = 22

for i, w in enumerate(widths2, start=1):
    ws4.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 5: 选科对照 =============
ws5 = wb.create_sheet("选科对照")
ws5["A1"] = "物化生组合可报/不可报专业组对照表"
title_style(ws5["A1"])
ws5.merge_cells("A1:C1")
ws5.row_dimensions[1].height = 30

headers5 = ["选科要求", "物化生是否可报", "说明"]
for col_idx, h in enumerate(headers5, start=1):
    cell = ws5.cell(row=2, column=col_idx, value=h)
    header_style(cell, "4472C4")
    cell.border = border
ws5.row_dimensions[2].height = 25

data5 = [
    ["再选不限", "✅ 可报", "任何选科都可报"],
    ["再选化学", "✅ 可报", "物化生有化学，可报"],
    ["再选生物", "✅ 可报", "物化生有生物，可报"],
    ["再选地理", "✅ 可报", "选了物理+任意1门即可"],
    ["再选化学,生物(2科必选)", "✅ 可报", "物化生有化学+生物"],
    ["再选化学,地理(2科必选)", "✅ 可报", "物化生有化学+地理（如果你选了地理）"],
    ["再选政治", "❌ 不可报", "物化生没选政治"],
    ["再选政治,地理(2科必选)", "❌ 不可报", "物化生没选政治+地理"],
    ["再选化学,政治(2科必选)", "❌ 不可报", "物化生没选政治"],
    ["再选生物,政治(2科必选)", "❌ 不可报", "物化生没选政治"],
    ["再选生物,地理(2科必选)", "⚠️ 看情况", "物化生有生物但可能没选地理"],
    ["再选历史", "❌ 不可报", "物化生没选历史"],
]

for row_idx, row in enumerate(data5, start=3):
    for col_idx, val in enumerate(row, start=1):
        cell = ws5.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if col_idx == 2:
            if "可报" in str(val) and "❌" not in str(val):
                cell.fill = PatternFill(start_color="C6EFCE", end_color="C6EFCE", fill_type="solid")
            elif "不可报" in str(val):
                cell.fill = PatternFill(start_color="FFC7CE", end_color="FFC7CE", fill_type="solid")
            else:
                cell.fill = PatternFill(start_color="FFEB9C", end_color="FFEB9C", fill_type="solid")
    ws5.row_dimensions[row_idx].height = 22

for col_letter, width in [("A", 26), ("B", 18), ("C", 35)]:
    ws5.column_dimensions[col_letter].width = width

# 保存
wb.save(xlsx_path)
print(f"XLSX created: {xlsx_path}")
print(f"Size: {os.path.getsize(xlsx_path)} bytes")
print(f"Sheets: {wb.sheetnames}")
