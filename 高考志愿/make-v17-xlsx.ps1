$xlsxPath = "D:\OpenClaw\data\.openclaw\workspace\高考志愿\方案V16-表格版.xlsx"
$officecli = "C:\Users\Administrator\AppData\Local\Programs\OneClaw\resources\resources\officecli\officecli.exe"

# Create the xlsx file
& $officecli xlsx $xlsxPath --action=create 2>&1 | Out-Null

# Sheet 1: 方案概要
& $officecli xlsx $xlsxPath --action=set --range="A1:F5" --sheet="Sheet1" --values="河南高考志愿方案V16（表格版）,;;;,,,;考生,物理类,470分,位次255054,超本科线43分;核心策略,学校优先+转专业,公办为主,优先省内,民办为辅;预算,4年9-10万,,,;更新时间,2026-07-01 17:42,,," 2>&1 | Out-Null

# Save and verify
Write-Host "XLSX created: $xlsxPath"
Get-Item $xlsxPath | Format-Table Name, Length, LastWriteTime
