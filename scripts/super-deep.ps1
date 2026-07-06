# 超级深度分析 - 凉夏进化版2.0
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

Write-Output "=== SUPER DEEP ANALYSIS ==="
Write-Output "Data: $total periods"
Write-Output ""

# === 1. POSITION-SPECIFIC DIGIT FREQUENCY ===
Write-Output "===== 1. POSITION-SPECIFIC DIGIT FREQUENCY ====="
$posNames = @("Bai","Shi","Ge")
$posFreq = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $posFreq[$pn] = @{}
    for ($d = 0; $d -le 9; $d++) { $posFreq[$pn][$d] = 0 }
    for ($i = 0; $i -lt $total; $i++) {
        $posFreq[$pn][$data[$i].n[$pos]]++
    }
    Write-Output "$pn frequency:"
    $sorted = $posFreq[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    $freqStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
    Write-Output "  $freqStr"
}
Write-Output ""

# === 2. DIGIT PAIR CORRELATION ===
Write-Output "===== 2. DIGIT PAIR CORRELATION ====="
# When digit X appears at position A, what digit tends to appear at position B?
$pairCorr = @{}
for ($i = 0; $i -lt $total; $i++) {
    for ($p1 = 0; $p1 -lt 3; $p1++) {
        for ($p2 = $p1+1; $p2 -lt 3; $p2++) {
            $key = "$p1-$p2-$($data[$i].n[$p1])-$($data[$i].n[$p2])"
            if (-not $pairCorr.ContainsKey($key)) { $pairCorr[$key] = 0 }
            $pairCorr[$key]++
        }
    }
}

# Find strong correlations
$strongCorr = $pairCorr.GetEnumerator() | Where-Object { $_.Value -ge 5 } | Sort-Object Value -Descending | Select-Object -First 10
Write-Output "Strong digit pair correlations (5+ occurrences):"
foreach ($c in $strongCorr) {
    $parts = $c.Key -split '-'
    Write-Output "  $($posNames[$parts[0]])=$($parts[2]) + $($posNames[$parts[1]])=$($parts[3]): $($c.Value)x"
}
Write-Output ""

# === 3. SUM TREND ANALYSIS ===
Write-Output "===== 3. SUM TREND ANALYSIS ====="
$sums = @()
for ($i = 0; $i -lt $total; $i++) {
    $sums += ($data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2])
}

# Moving average
$window = 10
$ma = @()
for ($i = $window; $i -lt $total; $i++) {
    $avg = ($sums[($i-$window)..($i-1)] | Measure-Object -Average).Average
    $ma += [math]::Round($avg, 1)
}

Write-Output "Sum trend (last 20 periods):"
$last20 = $sums[($total-20)..($total-1)]
$last20Str = $last20 -join ','
Write-Output "  $last20Str"

$lastMA = $ma[$ma.Count-1]
Write-Output "  Moving average (10-period): $lastMA"

# Sum volatility
$sumStdDev = [math]::Round(($sums | Measure-Object -StandardDeviation).StandardDeviation, 1)
Write-Output "  Standard deviation: $sumStdDev"
Write-Output ""

# === 4. SPAN TREND ANALYSIS ===
Write-Output "===== 4. SPAN TREND ANALYSIS ====="
$spans = @()
for ($i = 0; $i -lt $total; $i++) {
    $spans += (($data[$i].n | Measure-Object -Maximum).Maximum - ($data[$i].n | Measure-Object -Minimum).Minimum)
}

Write-Output "Span trend (last 20 periods):"
$last20Spans = $spans[($total-20)..($total-1)]
$last20SpansStr = $last20Spans -join ','
Write-Output "  $last20SpansStr"

$spanMA = [math]::Round(($spans[($total-10)..($total-1)] | Measure-Object -Average).Average, 1)
Write-Output "  Moving average (10-period): $spanMA"
Write-Output ""

# === 5. ODD/EVEN TREND ===
Write-Output "===== 5. ODD/EVEN TREND ====="
$oddCounts = @()
for ($i = 0; $i -lt $total; $i++) {
    $odd = 0
    for ($j = 0; $j -lt 3; $j++) { if ($data[$i].n[$j] % 2 -eq 1) { $odd++ } }
    $oddCounts += $odd
}

Write-Output "Odd count trend (last 20 periods):"
$last20Odd = $oddCounts[($total-20)..($total-1)]
$last20OddStr = $last20Odd -join ','
Write-Output "  $last20OddStr"

$oddDist = @{}
foreach ($o in $oddCounts) { if (-not $oddDist.ContainsKey($o)) { $oddDist[$o] = 0 }; $oddDist[$o]++ }
Write-Output "Odd count distribution:"
$sortedOdd = $oddDist.GetEnumerator() | Sort-Object Value -Descending
foreach ($o in $sortedOdd) {
    $pct = [math]::Round($o.Value / $total * 100, 1)
    Write-Output "  $($o.Key) odd: $($o.Value)x ($pct%)"
}
Write-Output ""

# === 6. BIG/SMALL TREND ===
Write-Output "===== 6. BIG/SMALL TREND ====="
$bigCounts = @()
for ($i = 0; $i -lt $total; $i++) {
    $big = 0
    for ($j = 0; $j -lt 3; $j++) { if ($data[$i].n[$j] -ge 5) { $big++ } }
    $bigCounts += $big
}

Write-Output "Big count trend (last 20 periods):"
$last20Big = $bigCounts[($total-20)..($total-1)]
$last20BigStr = $last20Big -join ','
Write-Output "  $last20BigStr"

$bigDist = @{}
foreach ($b in $bigCounts) { if (-not $bigDist.ContainsKey($b)) { $bigDist[$b] = 0 }; $bigDist[$b]++ }
Write-Output "Big count distribution:"
$sortedBig = $bigDist.GetEnumerator() | Sort-Object Value -Descending
foreach ($b in $sortedBig) {
    $pct = [math]::Round($b.Value / $total * 100, 1)
    Write-Output "  $($b.Key) big: $($b.Value)x ($pct%)"
}
Write-Output ""

# === 7. 012 ROUTE TREND ===
Write-Output "===== 7. 012 ROUTE TREND ====="
$route012 = @()
for ($i = 0; $i -lt $total; $i++) {
    $r = @()
    for ($j = 0; $j -lt 3; $j++) { $r += ($data[$i].n[$j] % 3) }
    $route012 += ($r -join '')
}

$routeFreq = @{}
foreach ($r in $route012) { if (-not $routeFreq.ContainsKey($r)) { $routeFreq[$r] = 0 }; $routeFreq[$r]++ }
Write-Output "012 route distribution:"
$sortedRoute = $routeFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
foreach ($r in $sortedRoute) {
    $pct = [math]::Round($r.Value / $total * 100, 1)
    Write-Output "  $($r.Key): $($r.Value)x ($pct%)"
}
Write-Output ""

# === 8. REPEAT NUMBER ANALYSIS ===
Write-Output "===== 8. REPEAT NUMBER ANALYSIS ====="
$repeatCount = 0
for ($i = 1; $i -lt $total; $i++) {
    for ($pos = 0; $pos -lt 3; $pos++) {
        if ($data[$i].n[$pos] -eq $data[$i-1].n[$pos]) {
            $repeatCount++
            break
        }
    }
}
$repeatPct = [math]::Round($repeatCount / ($total-1) * 100, 1)
Write-Output "Repeat rate: $repeatCount / $($total-1) = $repeatPct%"
Write-Output ""

# === 9. CONSECUTIVE NUMBER ANALYSIS ===
Write-Output "===== 9. CONSECUTIVE NUMBER ANALYSIS ====="
$consecCount = 0
for ($i = 0; $i -lt $total; $i++) {
    $sorted = $data[$i].n | Sort-Object
    if ($sorted[1] - $sorted[0] -eq 1 -and $sorted[2] - $sorted[1] -eq 1) {
        $consecCount++
    }
}
$consecPct = [math]::Round($consecCount / $total * 100, 1)
Write-Output "Consecutive numbers: $consecCount / $total = $consecPct%"
Write-Output ""

# === 10. BACKTEST WITH MORE PATTERNS ===
Write-Output "===== 10. BACKTEST WITH MORE PATTERNS ====="
# Test if combining multiple patterns improves accuracy
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Simple prediction based on most common digit at each position
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digitFreq = @{}
        for ($d = 0; $d -le 9; $d++) { $digitFreq[$d] = 0 }
        for ($i = [math]::Max(0, $histTotal-20); $i -lt $histTotal; $i++) {
            $digitFreq[$hist[$i].n[$pos]]++
        }
        
        $best = $digitFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($predNum -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (most common in last 20): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
