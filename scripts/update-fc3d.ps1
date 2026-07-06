$ErrorActionPreference = "Stop"
$jsonPath = "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json"
$json = Get-Content $jsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
$last = $json[$json.Count - 1]
Write-Output "Current last period: $($last.period), total: $($json.Count)"

# New data from Sina (scraped 2026-06-14)
$newPeriods = @(
    @{ period = "2026154"; nums = @(3,7,7) },
    @{ period = "2026155"; nums = @(4,0,9) }
)

$added = 0
foreach ($p in $newPeriods) {
    $exists = $false
    foreach ($item in $json) {
        if ($item.period -eq $p.period) { $exists = $true; break }
    }
    if (-not $exists) {
        $newObj = [PSCustomObject]@{ period = $p.period; nums = $p.nums }
        $json += $newObj
        $added++
        Write-Output "Added: $($p.period) = $($p.nums -join '')"
    }
}

if ($added -gt 0) {
    # Sort by period
    $json = $json | Sort-Object { $_.period }
    $json | ConvertTo-Json -Depth 5 | Set-Content $jsonPath -Encoding UTF8
    Write-Output "Saved. New total: $($json.Count)"
} else {
    Write-Output "No new periods to add."
}
