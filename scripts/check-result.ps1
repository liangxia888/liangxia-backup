# FC3D Auto Result Checker
# Run at 21:25 to check latest draw result
$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== FC3D Result Check ==="
Write-Output "Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Output ""

# Load our prediction
$pred = @(4,7,4), @(4,7,6), @(4,7,2), @(4,6,4), @(4,6,6)
$predStr = @("474","476","472","464","466")

# Group 6 predictions
$g6_5 = @(0,1,2,6,7)
$g6_6 = @(0,1,2,4,6,7)
$g6_7 = @(0,1,2,4,6,7,9)

Write-Output "Our predictions (2026151):"
Write-Output "  Straight: 474, 476, 472, 464, 466"
Write-Output "  Group6-5: 01267"
Write-Output "  Group6-6: 012467"
Write-Output "  Group6-7: 0124679"
Write-Output ""

# Try to fetch from sina
Write-Output "Fetching latest result..."

$html = $null
try {
    $html = Invoke-WebRequest -Uri "https://lotto.sina.cn/trend/qxc_qlc_proxy.d.html?lottoType=3d&actionType=chzs" -UseBasicParsing -TimeoutSec 15
} catch {
    Write-Output "  Sina fetch failed: $($_.Exception.Message)"
}

if ($html -and $html.Content) {
    $content = $html.Content
    # Try to extract latest period and numbers
    if ($content -match '2026151.*?(\d)\s*(\d)\s*(\d)') {
        Write-Output "  Found: 2026151 = $($Matches[1]) $($Matches[2]) $($Matches[3])"
        $actual = @([int]$Matches[1], [int]$Matches[2], [int]$Matches[3])
        
        # Check straight hits
        $actualStr = "$($actual[0])$($actual[1])$($actual[2])"
        Write-Output ""
        Write-Output "Result: $actualStr"
        Write-Output ""
        
        $straightHit = $false
        for ($i=0;$i-lt 5;$i++) {
            if ($predStr[$i] -eq $actualStr) {
                Write-Output "*** STRAIGHT HIT! $($predStr[$i]) ***"
                $straightHit = $true
            }
        }
        if (-not $straightHit) {
            Write-Output "No straight hit"
        }
        
        # Check Group6 hits
        $actualUnique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        
        $g6_5_hit = $true; foreach ($a in $actualUnique) { if ($g6_5 -notcontains $a) { $g6_5_hit = $false } }
        $g6_6_hit = $true; foreach ($a in $actualUnique) { if ($g6_6 -notcontains $a) { $g6_6_hit = $false } }
        $g6_7_hit = $true; foreach ($a in $actualUnique) { if ($g6_7 -notcontains $a) { $g6_7_hit = $false } }
        
        if ($g6_7_hit) { Write-Output "*** GROUP6-7 HIT! (0124679) ***" }
        if ($g6_6_hit) { Write-Output "*** GROUP6-6 HIT! (012467) ***" }
        if ($g6_5_hit) { Write-Output "*** GROUP6-5 HIT! (01267) ***" }
        
        # Position analysis
        Write-Output ""
        Write-Output "Position analysis:"
        Write-Output "  Bai: pred=4 actual=$($actual[0]) $(if(4 -eq $actual[0]){'HIT!'}else{'miss'})"
        Write-Output "  Shi: pred=7 actual=$($actual[1]) $(if(7 -eq $actual[1]){'HIT!'}else{'miss'})"
        Write-Output "  Ge:  pred=4 actual=$($actual[2]) $(if(4 -eq $actual[2]){'HIT!'}else{'miss'})"
    } else {
        Write-Output "  Could not parse 2026151 from HTML"
        Write-Output "  (May need browser to access)"
    }
} else {
    Write-Output "  No HTML content"
}

Write-Output ""
Write-Output "=== Check complete ==="
