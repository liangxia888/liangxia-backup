# -*- coding: utf-8 -*-
import openpyxl
from openpyxl.styles import Font, Alignment, Border, Side, PatternFill
from openpyxl.utils import get_column_letter

wb = openpyxl.Workbook()
ws = wb.active
ws.title = '请假记录'

# 标题
ws.merge_cells('A1:J1')
ws['A1'] = '足疗店员工请假申请表'
ws['A1'].font = Font(name='微软雅黑', size=16, bold=True)
ws['A1'].alignment = Alignment(horizontal='center', vertical='center')
ws.row_dimensions[1].height = 40

# 表头
headers = ['序号', '员工编号', '姓名', '岗位', '请假类型', '开始日期', '结束日期', '请假天数', '请假原因', '审批状态']
for col, h in enumerate(headers, 1):
    cell = ws.cell(row=2, column=col, value=h)
    cell.font = Font(name='微软雅黑', size=11, bold=True, color='FFFFFF')
    cell.fill = PatternFill(start_color='4472C4', end_color='4472C4', fill_type='solid')
    cell.alignment = Alignment(horizontal='center', vertical='center')
    cell.border = Border(
        left=Side(style='thin'), right=Side(style='thin'),
        top=Side(style='thin'), bottom=Side(style='thin')
    )
ws.row_dimensions[2].height = 25

# 示例数据
data = [
    [1, 'ZL001', '张三', '技师', '事假', '2026-06-15', '2026-06-16', 2, '家里有事', '待审批'],
    [2, 'ZL002', '李四', '技师', '病假', '2026-06-12', '2026-06-12', 1, '感冒发烧', '已批准'],
    [3, 'ZL003', '王五', '技师', '调休', '2026-06-20', '2026-06-20', 1, '上月加班调休', '已批准'],
    [4, 'ZL004', '赵六', '前台', '年假', '2026-07-01', '2026-07-05', 5, '回老家', '待审批'],
    [5, 'ZL005', '孙七', '技师', '事假', '2026-06-18', '2026-06-18', 1, '看病', '已驳回'],
]

thin_border = Border(
    left=Side(style='thin'), right=Side(style='thin'),
    top=Side(style='thin'), bottom=Side(style='thin')
)

status_colors = {
    '待审批': 'FFC000',
    '已批准': '70AD47',
    '已驳回': 'FF0000'
}

for row_idx, row_data in enumerate(data, 3):
    for col_idx, value in enumerate(row_data, 1):
        cell = ws.cell(row=row_idx, column=col_idx, value=value)
        cell.font = Font(name='微软雅黑', size=10)
        cell.alignment = Alignment(horizontal='center', vertical='center')
        cell.border = thin_border
        if col_idx == 10:
            color = status_colors.get(value, '000000')
            cell.font = Font(name='微软雅黑', size=10, bold=True, color=color)
    ws.row_dimensions[row_idx].height = 22

# 空行供填写
for row_idx in range(8, 18):
    for col_idx in range(1, 11):
        cell = ws.cell(row=row_idx, column=col_idx, value='')
        cell.border = thin_border
    ws.cell(row=row_idx, column=1, value=row_idx - 2)
    ws.cell(row=row_idx, column=1).font = Font(name='微软雅黑', size=10, color='999999')
    ws.cell(row=row_idx, column=1).alignment = Alignment(horizontal='center')
    ws.row_dimensions[row_idx].height = 22

# 列宽
widths = [6, 12, 10, 10, 10, 14, 14, 10, 20, 10]
for i, w in enumerate(widths, 1):
    ws.column_dimensions[get_column_letter(i)].width = w

# 备注
ws.merge_cells('A19:J19')
ws['A19'] = '备注：请假1天以内由店长审批，1天以上需经理审批。病假需提供医院证明。'
ws['A19'].font = Font(name='微软雅黑', size=9, italic=True, color='666666')

# 冻结表头
ws.freeze_panes = 'A3'

# 保存
filepath = r'D:\Documents\足疗店员工请假表.xlsx'
wb.save(filepath)
print(f'Done: {filepath}')
