$j = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json" -Raw -Encoding UTF8 | ConvertFrom-Json
Write-Output "First: $($j[0].period) Last: $($j[-1].period) Count: $($j.Count)"
