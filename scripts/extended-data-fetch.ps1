# Extended Data Fetch - 凉夏进化版38.0
# Try to get more historical data from Sina (paginate)
$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== EXTENDED DATA FETCH ==="
Write-Output ""

# Sina returns 50 periods per request, but maybe we can paginate
# Let's try different page numbers
$baseUrl = "https://lotto.sina.cn/trend/qxc_qlc_proxy.d.html?lottoType=3d&actionType=chzs"

# Try fetching with different offsets/pages
$pages = @(1, 2, 3, 4, 5, 6, 7, 8, 9, 10)
$allPeriods = @{}

foreach ($page in $pages) {
    Write-Output "Fetching page $page..."
    try {
        $url = "$baseUrl&page=$page"
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        $html = $response.Content
        
        # Parse period numbers
        $periodMatches = [regex]::Matches($html, '2026\d{3}')
        foreach ($match in $periodMatches) {
            $period = $match.Value
            if (-not $allPeriods.ContainsKey($period)) {
                $allPeriods[$period] = $true
            }
        }
        
        Write-Output "  Found $($periodMatches.Count) periods on page $page"
    } catch {
        Write-Output "  Error: $($_.Exception.Message)"
    }
    
    Start-Sleep -Seconds 1
}

Write-Output ""
Write-Output "Total unique periods found: $($allPeriods.Count)"
Write-Output "Periods: $(($allPeriods.Keys | Sort-Object) -join ', ')"
