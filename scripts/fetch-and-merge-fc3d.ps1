$ErrorActionPreference = "Stop"
$htmlPath = "D:\OpenClaw\data\.openclaw\workspace\cache\fc3d_sina_today.html"
$jsonPath = "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json"

Write-Output "=== Step 1: Fetch from Sina ==="
$url = "https://lotto.sina.cn/trend/qxc_qlc_proxy.d.html?lottoType=3d&actionType=chzs"
try {
    Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 15 -OutFile $htmlPath
    Write-Output "Downloaded OK"
} catch {
    Write-Output "Download failed: $($_.Exception.Message)"
    exit 1
}

Write-Output ""
Write-Output "=== Step 2: Parse HTML ==="
$html = Get-Content $htmlPath -Raw -Encoding UTF8

# The page is a JavaScript-rendered page. The actual data is embedded in JS.
# Look for data in script tags or JSON data patterns
$scriptMatches = [regex]::Matches($html, 'var\s+\w+\s*=\s*(\[.*?\]);', 'Singleline')
Write-Output "Script data blocks found: $($scriptMatches.Count)"

# Also look for period patterns like 2026xxx
$periodMatches = [regex]::Matches($html, '2026\d{3}')
Write-Output "Period references found: $($periodMatches.Count)"

# Try to find chartball spans
$ballPattern = 'chartball0[123][^>]*>(\d)<'
$ballMatches = [regex]::Matches($html, $ballPattern)
Write-Output "Chartball numbers found: $($ballMatches.Count)"

# Try another common pattern - look for class="red" or class="blue" ball numbers
$ballPattern2 = 'class="(red|blue|green)"[^>]*>(\d)<'
$ballMatches2 = [regex]::Matches($html, $ballPattern2)
Write-Output "Colored ball numbers found: $($ballMatches2.Count)"

# Look for td elements with numbers
$tdPattern = '<td[^>]*class="[^"]*ball[^"]*"[^>]*>(\d)</td>'
$tdMatches = [regex]::Matches($html, $tdPattern)
Write-Output "TD ball numbers found: $($tdMatches.Count)"

# Show a sample of the HTML around any 2026 period
if ($periodMatches.Count -gt 0) {
    $firstPeriod = $periodMatches[0]
    $startIdx = [Math]::Max(0, $firstPeriod.Index - 200)
    $endIdx = [Math]::Min($html.Length, $firstPeriod.Index + 500)
    $sample = $html.Substring($startIdx, $endIdx - $startIdx)
    Write-Output ""
    Write-Output "=== HTML sample around first period ==="
    Write-Output $sample
}
