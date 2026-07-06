# Quick data fetch from cjcp.cn (limited)
$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== QUICK CJCP.CN FETCH ==="

$earlyPeriods = @{}
$count = 0

for ($i = 1; $i -le 50; $i++) {
    $period = "2026" + $i.ToString("D3")
    $url = "https://www.cjcp.cn/kaijiang/3d/index.php?qh=$period"
    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
        $html = $response.Content
        if ($html -match 'class="red_ball">(\d)</span>.*?class="red_ball">(\d)</span>.*?class="red_ball">(\d)</span>') {
            $d1 = $matches[1]; $d2 = $matches[2]; $d3 = $matches[3]
            $earlyPeriods[$period] = "$d1,$d2,$d3"
            Write-Output "  $period = $d1 $d2 $d3"
            $count++
        }
    } catch {
        Write-Output "  $period - Error"
        break
    }
    Start-Sleep -Milliseconds 2000
    if ($count -ge 20) { break }
}

Write-Output ""
Write-Output "Got $($earlyPeriods.Count) periods"

# Save to file if we got any
if ($earlyPeriods.Count -gt 0) {
    $outputFile = "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-early-manual.csv"
    $earlyPeriods.GetEnumerator() | Sort-Object Name | ForEach-Object {
        "$($_.Key),$($_.Value)"
    } | Out-File -FilePath $outputFile -Encoding UTF8
    Write-Output "Saved to $outputFile"
}
