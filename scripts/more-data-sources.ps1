# Try to get data from kaijiang.com or other sources
$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== TRYING OTHER DATA SOURCES ==="
Write-Output ""

# Try kaijiang.com
Write-Output "Source 1: kaijiang.com..."
try {
    $url = "https://www.kaijiang.com/fc3d/"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    $html = $response.Content
    Write-Output "  Response length: $($html.Length)"
    # Look for period patterns
    $periodMatches = [regex]::Matches($html, '2026\d{3}')
    Write-Output "  Found $($periodMatches.Count) period matches"
    if ($periodMatches.Count -gt 0) {
        Write-Output "  First few: $(($periodMatches | Select-Object -First 5 | ForEach-Object { $_.Value }) -join ', ')"
    }
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

# Try zhcw.com API
Write-Output ""
Write-Output "Source 2: zhcw.com API..."
try {
    $url = "https://www.zhcw.com/api/lottery/fc3d/kjxx?pageNo=1&pageSize=100"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    Write-Output "  Response length: $($response.Content.Length)"
    Write-Output "  Content preview: $($response.Content.Substring(0, [math]::Min(200, $response.Content.Length)))"
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

# Try 55125.cn
Write-Output ""
Write-Output "Source 3: 55125.cn..."
try {
    $url = "https://www.55125.cn/fc3d/kj/"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    $html = $response.Content
    Write-Output "  Response length: $($html.Length)"
    $periodMatches = [regex]::Matches($html, '2026\d{3}')
    Write-Output "  Found $($periodMatches.Count) period matches"
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

# Try aicai.com
Write-Output ""
Write-Output "Source 4: aicai.com..."
try {
    $url = "https://www.aicai.com/fc3d/history/"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    $html = $response.Content
    Write-Output "  Response length: $($html.Length)"
    $periodMatches = [regex]::Matches($html, '2026\d{3}')
    Write-Output "  Found $($periodMatches.Count) period matches"
} catch {
    Write-Output "  Error: $($_.Exception.Message)"
}

Write-Output ""
Write-Output "=== DONE ==="
