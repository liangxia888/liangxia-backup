$ErrorActionPreference = "Stop"
$filePath = "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json"
$json = Get-Content $filePath -Raw -Encoding UTF8 | ConvertFrom-Json
$newEntry = [PSCustomObject]@{period="2026159"; nums=@(9,9,5)}
$existingPeriods = @($json | ForEach-Object { $_.period })
if ("2026159" -in $existingPeriods) {
    Write-Output "Period 2026159 already exists, skipping."
} else {
    $jsonArr = [System.Collections.ArrayList]@($json)
    $jsonArr.Add($newEntry) | Out-Null
    $jsonArr | ConvertTo-Json -Depth 5 | Set-Content $filePath -Encoding UTF8
    Write-Output "Added 2026159: 9,9,5. Total periods: $($jsonArr.Count)"
}
