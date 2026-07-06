# Try alternative data sources for extended history
$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== ALTERNATIVE DATA SOURCES ==="
Write-Output ""

# Source 1: Try cjcp.cn (slower, but might get more data)
Write-Output "Source 1: cjcp.cn (slow fetch)..."
$earlyPeriods = @{}
for ($i = 1; $i -le 100; $i++) {
    $period = "2026" + $i.ToString("D3")
    $url = "https://www.cjcp.cn/kaijiang/3d/index.php?qh=$period"
    try {
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        $html = $response.Content
        if ($html -match 'class="red_ball">(\d)</span>.*?class="red_ball">(\d)</span>.*?class="red_ball">(\d)</span>') {
            $d1 = $matches[1]; $d2 = $matches[2]; $d3 = $matches[3]
            $earlyPeriods[$period] = "$d1,$d2,$d3"
            Write-Output "  $period = $d1 $d2 $d3"
        }
    } catch {
        # IP might be blocked
        Write-Output "  $period - Error (IP blocked?)"
        break
    }
    Start-Sleep -Milliseconds 1500  # Slow down to avoid IP block
}
Write-Output "  Got $($earlyPeriods.Count) periods from cjcp.cn"

# Source 2: Try lottery.gov.cn API
Write-Output ""
Write-Output "Source 2: lottery.gov.cn API..."
try {
    $apiUrl = "https://www.lottery.gov.cn/api/lottery_kj_detail_new.jspx?_ltype=fc3d&_term=2026"
    $response = Invoke-WebRequest -Uri $apiUrl -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    Write-Output "  Response length: $($response.Content.Length)"
    Write-Output "  Content preview: $($response.Content.Substring(0, [math]::Min(200, $response.Content.Length)))"
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

# Source 3: Try datachart.500.com
Write-Output ""
Write-Output "Source 3: datachart.500.com..."
try {
    $url = "https://datachart.500.com/fc3d/history/newinc/history.php?start=2026001&end=2026150"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    Write-Output "  Response length: $($response.Content.Length)"
    Write-Output "  Content preview: $($response.Content.Substring(0, [math]::Min(200, $response.Content.Length)))"
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

# Source 4: Try 17500.com
Write-Output ""
Write-Output "Source 4: 17500.com..."
try {
    $url = "https://www.17500.cn/fc3d/details.php"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    Write-Output "  Response length: $($response.Content.Length)"
    Write-Output "  Content preview: $($response.Content.Substring(0, [math]::Min(200, $response.Content.Length)))"
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

Write-Output ""
Write-Output "=== SUMMARY ==="
Write-Output "Early periods from cjcp.cn: $($earlyPeriods.Count)"
