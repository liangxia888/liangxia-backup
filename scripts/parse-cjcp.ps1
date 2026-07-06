# Parse cjcp.cn data
$ErrorActionPreference = "SilentlyContinue"

$url = "https://www.cjcp.cn/kaijiang/3d/"
$content = curl.exe -sL $url -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36" --connect-timeout 10 -m 15 2>&1
$content = $content -join "`n"

Write-Output "Content length: $($content.Length)"
Write-Output ""

# Try to find period numbers
$periods = [regex]::Matches($content, '2026\d{3}')
Write-Output "Periods found: $($periods.Count)"
Write-Output ""

# Try to find lottery numbers
$lotteryNumbers = [regex]::Matches($content, 'class="ball_red">(\d)</span>')
Write-Output "Lottery numbers found: $($lotteryNumbers.Count)"

if ($lotteryNumbers.Count -gt 0) {
    Write-Output ""
    Write-Output "First 20 numbers:"
    for ($i = 0; $i -lt [math]::Min(20, $lotteryNumbers.Count); $i++) {
        Write-Output "  $($lotteryNumbers[$i].Groups[1].Value)"
    }
}

Write-Output ""
Write-Output "Looking for other patterns..."

# Try different patterns
$patterns = @(
    'ball_red">(\d)</span>',
    'class="red">(\d)</span>',
    '<span class="red">(\d)</span>',
    '(\d)\s+(\d)\s+(\d)',
    '开奖号码.*?(\d)\s+(\d)\s+(\d)'
)

foreach ($pattern in $patterns) {
    $matches = [regex]::Matches($content, $pattern)
    if ($matches.Count -gt 0) {
        Write-Output "Pattern '$pattern': $($matches.Count) matches"
        for ($i = 0; $i -lt [math]::Min(5, $matches.Count); $i++) {
            Write-Output "  $($matches[$i].Value)"
        }
        Write-Output ""
    }
}
