# 趋势性窄距模式检测
# 不要求严格AP，只要求趋势方向一致

$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }
$total = $data.Count

$posNames = @("bai","shi","ge")

Write-Output "=== 趋势性窄距模式检测 ==="
Write-Output ""

# For each position, for each digit, analyze distance trends
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "===== $pn ====="
    
    for ($target = 0; $target -le 9; $target++) {
        # Find all occurrences
        $dists = @()
        for ($i = 0; $i -lt $total - 1; $i++) {
            if ($data[$i].n[$pos] -eq $target) {
                $dists += ($data[$i+1].n[$pos] - $target)
            }
        }
        
        if ($dists.Count -lt 4) { continue }
        
        # Check recent trend (last 3-5 distances)
        $n = [math]::Min(5, $dists.Count)
        $recent = $dists[($dists.Count-$n)..($dists.Count-1)]
        
        # Calculate linear regression slope
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0
        for ($k = 0; $k -lt $n; $k++) {
            $x = $k; $y = $recent[$k]
            $sumX += $x; $sumY += $y; $sumXY += ($x * $y); $sumX2 += ($x * $x)
        }
        $denom = $n * $sumX2 - $sumX * $sumX
        if ($denom -eq 0) { continue }
        $slope = ($n * $sumXY - $sumX * $sumY) / $denom
        
        # If slope is significant (absolute value > 0.3), there's a trend
        if ([math]::Abs($slope) -gt 0.3) {
            $trendDir = if ($slope -gt 0) { "INCREASING" } else { "DECREASING" }
            $nextDist = [math]::Round($recent[$n-1] + $slope)
            $predNum = $target + $nextDist
            
            if ($predNum -ge 0 -and $predNum -le 9) {
                $recentStr = $recent -join ","
                Write-Output "  $pn=$target ($($dists.Count)x): $trendDir (slope=$([math]::Round($slope,2)))"
                Write-Output "    recent_dist: $recentStr"
                Write-Output "    PREDICT: $predNum"
                Write-Output ""
            }
        }
    }
}

# === Backtest trend prediction ===
Write-Output "=== BACKTESTING: Trend Prediction ==="
Write-Output ""

$correct = 0
$totalTests = 0
$posHits = @{bai=0;shi=0;ge=0}
$posTotal = @{bai=0;shi=0;ge=0}

for ($testIdx = 30; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $digit = $hist[$histTotal-1].n[$pos]
        
        # Build distance sequence
        $dists = @()
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $dists += ($hist[$i+1].n[$pos] - $digit)
            }
        }
        
        if ($dists.Count -lt 5) { continue }
        
        $n = [math]::Min(5, $dists.Count)
        $recent = $dists[($dists.Count-$n)..($dists.Count-1)]
        
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0
        for ($k = 0; $k -lt $n; $k++) {
            $x = $k; $y = $recent[$k]
            $sumX += $x; $sumY += $y; $sumXY += ($x * $y); $sumX2 += ($x * $x)
        }
        $denom = $n * $sumX2 - $sumX * $sumX
        if ($denom -eq 0) { continue }
        $slope = ($n * $sumXY - $sumX * $sumY) / $denom
        
        if ([math]::Abs($slope) -gt 0.3) {
            $totalTests++
            $posTotal[$pn]++
            
            $nextDist = [math]::Round($recent[$n-1] + $slope)
            $predNum = $digit + $nextDist
            $actualNum = $actual.n[$pos]
            
            if ($predNum -ge 0 -and $predNum -le 9) {
                if ($predNum -eq $actualNum) {
                    $correct++
                    $posHits[$pn]++
                }
            }
        }
    }
}

Write-Output "Total tests: $totalTests"
Write-Output "Correct: $correct"
if ($totalTests -gt 0) {
    Write-Output "Accuracy: $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""
Write-Output "By position:"
foreach ($pn in $posNames) {
    if ($posTotal[$pn] -gt 0) {
        Write-Output ("  {0}: {1} / {2} = {3}%" -f $pn, $posHits[$pn], $posTotal[$pn], ([math]::Round($posHits[$pn]/$posTotal[$pn]*100,1)))
    }
}
