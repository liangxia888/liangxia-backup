# -*- coding: utf-8 -*-
"""创建V16方案表格版xlsx文件"""
import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

xlsx_path = r"D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V16-表格版.xlsx"

# 删除旧文件
if os.path.exists(xlsx_path):
    os.remove(xlsx_path)

wb = Workbook()

# 通用样式
def header_style(cell):
    cell.font = Font(bold=True, color="FFFFFF", size=12)
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.fill = PatternFill(start_color="4472C4", end_color="4472C4", fill_type="solid")

def red_header(cell):
    cell.font = Font(bold=True, color="FFFFFF", size=12)
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.fill = PatternFill(start_color="C00000", end_color="C00000", fill_type="solid")

def yellow_header(cell):
    cell.font = Font(bold=True, size=12)
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.fill = PatternFill(start_color="FFC000", end_color="FFC000", fill_type="solid")

def green_header(cell):
    cell.font = Font(bold=True, color="FFFFFF", size=12)
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.fill = PatternFill(start_color="00B050", end_color="00B050", fill_type="solid")

def title_style(cell):
    cell.font = Font(bold=True, color="FFFFFF", size=16)
    cell.alignment = Alignment(horizontal="center", vertical="center")
    cell.fill = PatternFill(start_color="FF0000", end_color="FF0000", fill_type="solid")

border = Border(left=Side(style='thin'), right=Side(style='thin'), top=Side(style='thin'), bottom=Side(style='thin'))

# ============= Sheet 1: 方案概要 =============
ws1 = wb.active
ws1.title = "方案概要"

ws1["A1"] = "河南高考志愿方案V16（表格版）"
title_style(ws1["A1"])
ws1.merge_cells("A1:F1")
ws1.row_dimensions[1].height = 30

data1 = [
    ["考生", "物理类", "470分", "位次255,054", "超本科线43分", ""],
    ["核心策略", "学校优先+转专业", "公办为主", "优先省内", "民办为辅", ""],
    ["预算", "4年9-10万", "", "", "", ""],
    ["更新时间", "2026-07-01 17:42", "", "", "", ""],
]
for row_idx, row in enumerate(data1, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws1.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        if col_idx == 1:
            cell.font = Font(bold=True, size=11)
            cell.fill = PatternFill(start_color="DDEBF7", end_color="DDEBF7", fill_type="solid")
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)

# 列宽
for col_letter, width in [("A", 12), ("B", 18), ("C", 12), ("D", 18), ("E", 18), ("F", 12)]:
    ws1.column_dimensions[col_letter].width = width

# ============= Sheet 2: 冲-8所 =============
ws2 = wb.create_sheet("冲-8所")

headers2 = ["序号", "学校", "类型", "学费(元/年)", "计算机实力", "2025年位次", "备注"]
for col_idx, h in enumerate(headers2, start=1):
    cell = ws2.cell(row=1, column=col_idx, value=h)
    red_header(cell)
    cell.border = border
ws2.row_dimensions[1].height = 25

data2 = [
    [1, "黄河科技学院", "省内民办", 17000, "⭐⭐⭐⭐⭐", 254511, "河南民办一哥，转专业政策好"],
    [2, "郑州商学院", "省内民办", 16000, "⭐⭐⭐⭐", 270000, "商科+计算机"],
    [3, "郑州工商学院", "省内民办", 16000, "⭐⭐⭐", 300000, "工商+计算机"],
    [4, "郑州西亚斯学院", "省内民办", 17000, "⭐⭐⭐", 290000, "外语+计算机"],
    [5, "郑州升达经贸管理学院", "省内民办", 16000, "⭐⭐⭐", 290000, "经管+计算机"],
    [6, "郑州财经学院", "省内民办", 16000, "⭐⭐", 290000, "财经+计算机"],
    [7, "塔里木大学", "省外公办", 5000, "⭐⭐⭐", 244712, "新疆公办，211对口支援"],
    [8, "喀什大学", "省外公办", 5000, "⭐⭐", 270000, "新疆公办"],
]

for row_idx, row in enumerate(data2, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws2.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFE4E1", end_color="FFE4E1", fill_type="solid")
    ws2.row_dimensions[row_idx].height = 22

# 列宽
widths2 = [8, 22, 12, 14, 14, 14, 30]
for i, w in enumerate(widths2, start=1):
    ws2.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 3: 稳-24所 =============
ws3 = wb.create_sheet("稳-24所")

headers3 = ["序号", "学校", "类型", "学费(元/年)", "计算机实力", "2025年位次", "备注"]
for col_idx, h in enumerate(headers3, start=1):
    cell = ws3.cell(row=1, column=col_idx, value=h)
    yellow_header(cell)
    cell.border = border
ws3.row_dimensions[1].height = 25

data3 = [
    [9, "河南工程学院", "省内公办", 5000, "⭐⭐⭐", 320000, "公办，郑州，转专业王牌"],
    [10, "河南科技学院", "省内公办", 5000, "⭐⭐⭐", 330000, "公办，新乡"],
    [11, "洛阳理工学院", "省内公办", 5000, "⭐⭐⭐", 290000, "公办，洛阳"],
    [12, "黄淮学院", "省内公办", 5000, "⭐⭐⭐", 300000, "公办，驻马店"],
    [13, "河南城建学院", "省内公办", 5000, "⭐⭐", 290000, "公办，平顶山"],
    [14, "南阳理工学院", "省内公办", 5000, "⭐⭐", 300000, "公办，南阳"],
    [15, "河南工学院", "省内公办", 5000, "⭐⭐", 300000, "公办，郑州"],
    [16, "安阳工学院", "省内公办", 5000, "⭐⭐", 300000, "公办，安阳"],
    [17, "平顶山学院", "省内公办", 5000, "⭐⭐", 300000, "公办，平顶山"],
    [18, "信阳农林学院", "省内公办", 5000, "⭐⭐", 300000, "公办，信阳"],
    [19, "新乡学院", "省内公办", 5000, "⭐⭐", 310000, "公办，新乡"],
    [20, "河南牧业经济学院", "省内公办", 5000, "⭐⭐", 340000, "公办，郑州"],
    [21, "许昌学院(特色组)", "省内公办", 5000, "⭐⭐", 340000, "公办，许昌"],
    [22, "周口师范学院(特色组)", "省内公办", 5000, "⭐", 340000, "公办，周口"],
    [23, "商丘师范学院(特色组)", "省内公办", 5000, "⭐", 345000, "公办，商丘"],
    [24, "安阳师范学院(特色组)", "省内公办", 5000, "⭐", 345000, "公办，安阳"],
    [25, "河南财政金融学院", "省内公办", 5000, "⭐", 340000, "公办，郑州"],
    [26, "黄河交通学院", "省内民办", 15000, "⭐⭐", 270000, "交通+计算机"],
    [27, "郑州工业应用技术学院", "省内民办", 15000, "⭐⭐⭐", 280000, "工业+计算机"],
    [28, "安阳学院", "省内民办", 15000, "⭐⭐", 270000, "综合+计算机"],
    [29, "商丘工学院", "省内民办", 15000, "⭐⭐", 270000, "工学+计算机"],
    [30, "信阳学院", "省内民办", 15000, "⭐⭐", 280000, "师范+计算机"],
    [31, "新乡医学院三全学院", "省内民办", 16000, "⭐⭐", 280000, "医学+信息"],
    [32, "河南开封科技传媒学院", "省内民办", 16000, "⭐⭐⭐", 260000, "传媒+计算机"],
]

for row_idx, row in enumerate(data3, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws3.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="FFF8DC", end_color="FFF8DC", fill_type="solid")
    ws3.row_dimensions[row_idx].height = 22

widths3 = [8, 24, 12, 14, 14, 14, 28]
for i, w in enumerate(widths3, start=1):
    ws3.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 4: 保-16所 =============
ws4 = wb.create_sheet("保-16所")

headers4 = ["序号", "学校", "类型", "学费(元/年)", "计算机实力", "2025年位次", "备注"]
for col_idx, h in enumerate(headers4, start=1):
    cell = ws4.cell(row=1, column=col_idx, value=h)
    green_header(cell)
    cell.border = border
ws4.row_dimensions[1].height = 25

data4 = [
    [33, "郑州师范学院", "省内公办", 5000, "⭐", 340000, "公办，郑州"],
    [34, "洛阳师范学院", "省内公办", 5000, "⭐", 345000, "公办，洛阳"],
    [35, "南阳师范学院", "省内公办", 5000, "⭐", 345000, "公办，南阳"],
    [36, "许昌学院", "省内公办", 5000, "⭐", 348358, "公办，许昌（兜底）"],
    [37, "河南工学院(中外合作)", "省内公办", 18000, "⭐⭐", 340000, "公办中外合作"],
    [38, "黄淮学院(中外合作)", "省内公办", 18000, "⭐⭐", 340000, "公办中外合作"],
    [39, "河南工程学院(中外合作)", "省内公办", 18000, "⭐⭐", 340000, "公办中外合作"],
    [40, "甘肃民族师范学院", "省外公办", 5000, "⭐⭐", 310000, "甘肃公办"],
    [41, "河西学院", "省外公办", 5000, "⭐⭐", 310000, "甘肃公办"],
    [42, "陇东学院", "省外公办", 5000, "⭐⭐", 320000, "甘肃公办"],
    [43, "宁夏师范学院", "省外公办", 5000, "⭐⭐", 320000, "宁夏公办"],
    [44, "北方民族大学", "省外公办", 5000, "⭐⭐", 320000, "宁夏公办"],
    [45, "玉林师范学院", "省外公办", 5000, "⭐⭐", 310000, "广西公办"],
    [46, "河池学院", "省外公办", 5000, "⭐⭐", 320000, "广西公办"],
    [47, "贺州学院", "省外公办", 5000, "⭐⭐", 330000, "广西公办"],
    [48, "萍乡学院", "省外公办", 5000, "⭐", 340000, "江西公办"],
]

for row_idx, row in enumerate(data4, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws4.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        if row_idx % 2 == 0:
            cell.fill = PatternFill(start_color="E0F8E0", end_color="E0F8E0", fill_type="solid")
    ws4.row_dimensions[row_idx].height = 22

widths4 = [8, 26, 14, 14, 14, 14, 28]
for i, w in enumerate(widths4, start=1):
    ws4.column_dimensions[get_column_letter(i)].width = w

# ============= Sheet 5: 转专业攻略 =============
ws5 = wb.create_sheet("转专业攻略")

headers5 = ["时间", "行动"]
for col_idx, h in enumerate(headers5, start=1):
    cell = ws5.cell(row=1, column=col_idx, value=h)
    yellow_header(cell)
    cell.border = border
ws5.row_dimensions[1].height = 25

data5 = [
    ["🎯 入学前(8月)", "拿到录取通知书后立刻查学校转专业政策"],
    ["🎯 入学前(8月)", "联系学长学姐了解目标专业（计算机/软件工程/AI）"],
    ["📚 大一上学期", "GPA冲3.5+（转专业硬门槛，95%学校要求GPA前30%）"],
    ["🏆 大一上学期", "参加ACM/蓝桥杯/互联网+竞赛（加分项）"],
    ["💻 大一上学期", "自学Python/Java/C++（面试必考）"],
    ["💻 大一上学期", "刷LeetCode（200题以上）"],
    ["📝 大一下学期", "提交转专业申请（3-4月）"],
    ["🎤 大一下学期", "准备转专业笔试+面试"],
    ["📞 大一下学期", "联系目标学院辅导员+院长"],
    ["🔄 备选方案", "辅修计算机（不转专业也能学）"],
    ["🔄 备选方案", "双学位（多花一年时间）"],
    ["🎓 备选方案", "跨考计算机研究生（终极方案）"],
]

for row_idx, row in enumerate(data5, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws5.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="left", vertical="center", wrap_text=True)
        if col_idx == 1:
            cell.font = Font(bold=True, size=11)
            cell.fill = PatternFill(start_color="DDEBF7", end_color="DDEBF7", fill_type="solid")
    ws5.row_dimensions[row_idx].height = 28

ws5.column_dimensions["A"].width = 22
ws5.column_dimensions["B"].width = 60

# ============= Sheet 6: 4年费用 =============
ws6 = wb.create_sheet("4年费用")

headers6 = ["类型", "占比", "学费(元/年)", "4年总学费(元)"]
for col_idx, h in enumerate(headers6, start=1):
    cell = ws6.cell(row=1, column=col_idx, value=h)
    header_style(cell)
    cell.border = border
ws6.row_dimensions[1].height = 25

data6 = [
    ["省内公办", "50%", 5000, 10000],
    ["省外公办", "10%", 5000, 2000],
    ["民办", "30%", "15000-17000", "60000-68000"],
    ["中外合作", "10%", 18000, 7200],
    ["总计学费", "—", "~9400", "~37600"],
    ["住宿+生活+杂费", "—", "—", "50000-60000"],
    ["🎯 4年总费用", "—", "—", "约9-10万"],
]

for row_idx, row in enumerate(data6, start=2):
    for col_idx, val in enumerate(row, start=1):
        cell = ws6.cell(row=row_idx, column=col_idx, value=val)
        cell.border = border
        cell.alignment = Alignment(horizontal="center", vertical="center")
        if row_idx == 8:  # 总计行
            cell.font = Font(bold=True, size=14, color="FF0000")
            cell.fill = PatternFill(start_color="FFFF00", end_color="FFFF00", fill_type="solid")
        elif row_idx in [6, 7]:
            cell.font = Font(bold=True)
            cell.fill = PatternFill(start_color="E7E6E6", end_color="E7E6E6", fill_type="solid")

widths6 = [20, 10, 18, 22]
for i, w in enumerate(widths6, start=1):
    ws6.column_dimensions[get_column_letter(i)].width = w

# 保存
wb.save(xlsx_path)
print(f"✅ XLSX已创建: {xlsx_path}")
print(f"   大小: {os.path.getsize(xlsx_path)} 字节")

# 检查sheet列表
print(f"\nSheet列表:")
for s in wb.sheetnames:
    print(f"  - {s}")
