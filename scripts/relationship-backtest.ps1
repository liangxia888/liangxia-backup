# 关联模式回测 - 凉夏进化版28.0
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

$posNames = @("Bai","Shi","Ge")

Write-Output "=== RELATIONSHIP PATTERN BACKTEST ==="
Write-Output ""

# Build cross-position models
Write-Output "Building cross-position models..."

# For each position, use the other two positions as features
$posWeights = @{
    Bai = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    Shi = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}
    Ge  = @{freq=0.05; trans=0.3;  hot=0.54; cold=0.19; posfreq=0.63}
}

$transPattern = @{
    Bai = @{2=5; 4=2; 7=4; 8=5}
    Shi = @{2=7; 1=0; 8=1; 9=2}
    Ge  = @{7=4; 6=0; 4=3; 3=2}
}
$hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
$coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
$posFreq = @{
    Bai = @{2=23; 4=20; 6=16; 5=16; 0=14}
    Shi = @{1=22; 8=18; 2=16; 6=15; 0=15}
    Ge  = @{4=20; 2=19; 6=17; 0=16; 7=16}
}

function Get-BaseScores($hist, $histTotal, $pos) {
    $pn = $posNames[$pos]
    $weights = $posWeights[$pn]
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }

    $distSeq = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) { $distSeq += ($hist[$i+1].n[$pos] - $digit) }
    }
    if ($distSeq.Count -ge 3) {
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        foreach ($d in $freq.Keys) {
            $nn = $digit + $d
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] * $weights.freq }
        }
    }
    if ($transPattern[$pn].ContainsKey($digit)) { $scores[$transPattern[$pn][$digit]] += 5 * $weights.trans }
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }
    foreach ($d in $posFreq[$pn].Keys) { $scores[$d] += $posFreq[$pn][$d] / 10 * $weights.posfreq }
    return $scores
}

function Get-CrossScores($hist, $histTotal, $pos) {
    # Use previous period's other positions to predict current position
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    if ($histTotal -lt 3) { return $scores }
    
    # Build cross-position correlation from history
    $corr = @{}
    for ($i = 1; $i -lt $histTotal; $i++) {
        $prev = $hist[$i-1].n
        $curr = $hist[$i].n[$pos]
        
        # Use other positions from previous period as features
        for ($j = 0; $j -lt 3; $j++) {
            if ($j -ne $pos) {
                $key = "$j-$($prev[$j])->$curr"
                if (-not $corr.ContainsKey($key)) { $corr[$key] = 0 }
                $corr[$key]++
            }
        }
    }
    
    # Predict based on current period's other positions
    $lastPrev = $hist[$histTotal-1].n
    for ($j = 0; $j -lt 3; $j++) {
        if ($j -ne $pos) {
            $key = "$j-$($lastPrev[$j])->"
            foreach ($cKey in $corr.Keys) {
                if ($cKey -match "^$j-$($lastPrev[$j])->(\d)$") {
                    $scores[[int]$matches[1]] += $corr[$cKey]
                }
            }
        }
    }
    
    return $scores
}

function Get-SumSpanScores($hist, $histTotal, $pos) {
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    if ($histTotal -lt 3) { return $scores }
    
    # Build sum-to-next-sum correlation
    $sumCorr = @{}
    $spanCorr = @{}
    
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        $sum1 = $hist[$i].n[0] + $hist[$i].n[1] + $hist[$i].n[2]
        $sum2 = $hist[$i+1].n[0] + $hist[$i+1].n[1] + $hist[$i+1].n[2]
        $span1 = ($hist[$i].n | Measure-Object -Maximum).Maximum - ($hist[$i].n | Measure-Object -Minimum).Minimum
        $span2 = ($hist[$i+1].n | Measure-Object -Maximum).Maximum - ($hist[$i+1].n | Measure-Object -Minimum).Minimum
        
        $sumKey = "$sum1->$sum2"
        $spanKey = "$span1->$span2"
        
        if (-not $sumCorr.ContainsKey($sumKey)) { $sumCorr[$sumKey] = 0 }
        if (-not $spanCorr.ContainsKey($spanKey)) { $spanCorr[$spanKey] = 0 }
        $sumCorr[$sumKey]++
        $spanCorr[$spanKey]++
    }
    
    # Predict based on current sum and span
    $currentSum = $hist[$histTotal-1].n[0] + $hist[$histTotal-1].n[1] + $hist[$histTotal-1].n[2]
    $currentSpan = ($hist[$histTotal-1].n | Measure-Object -Maximum).Maximum - ($hist[$histTotal-1].n | Measure-Object -Minimum).Minimum
    
    # Find predicted next sum and span
    $predictedSum = @{}
    $predictedSpan = @{}
    
    foreach ($key in $sumCorr.Keys) {
        if ($key -match "^$currentSum->(\d+)$") {
            $predictedSum[[int]$matches[1]] = $sumCorr[$key]
        }
    }
    
    foreach ($key in $spanCorr.Keys) {
        if ($key -match "^$currentSpan->(\d+)$") {
            $predictedSpan[[int]$matches[1]] = $spanCorr[$key]
        }
    }
    
    # Score digits based on whether they fit predicted sum/span
    $topSum = $predictedSum.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    $topSpan = $predictedSpan.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    
    if ($topSum) {
        # Find digits that would contribute to predicted sum
        $otherSum = 0
        for ($j = 0; $j -lt 3; $j++) {
            if ($j -ne $pos) { $otherSum += $hist[$histTotal-1].n[$j] }
        }
        $targetDigit = $topSum.Key - $otherSum
        if ($targetDigit -ge 0 -and $targetDigit -le 9) {
            $scores[$targetDigit] += $topSum.Value * 2
        }
    }
    
    return $scores
}

# Backtest combined model
Write-Output "Backtesting combined model with cross-position patterns..."
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $baseScores = Get-BaseScores $hist $histTotal $pos
        $crossScores = Get-CrossScores $hist $histTotal $pos
        $sumSpanScores = Get-SumSpanScores $hist $histTotal $pos
        
        # Combine scores
        $combined = @{}
        for ($d = 0; $d -le 9; $d++) {
            $combined[$d] = $baseScores[$d] + $crossScores[$d] * 0.5 + $sumSpanScores[$d] * 0.3
        }
        
        $best = $combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        
        $totalTests++
        if ($predNum -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Combined model backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# Current prediction
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Combined model predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $baseScores = Get-BaseScores $data $total $pos
    $crossScores = Get-CrossScores $data $total $pos
    $sumSpanScores = Get-SumSpanScores $data $total $pos
    
    $combined = @{}
    for ($d = 0; $d -le 9; $d++) {
        $combined[$d] = $baseScores[$d] + $crossScores[$d] * 0.5 + $sumSpanScores[$d] * 0.3
    }
    
    $sorted = $combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
    Write-Output "  $($posNames[$pos]): $topStr"
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiScores = Get-BaseScores $data $total 0
$shiScores = Get-BaseScores $data $total 1
$geScores = Get-BaseScores $data $total 2

$baiCross = Get-CrossScores $data $total 0
$shiCross = Get-CrossScores $data $total 1
$geCross = Get-CrossScores $data $total 2

$baiSum = Get-SumSpanScores $data $total 0
$shiSum = Get-SumSpanScores $data $total 1
$geSum = Get-SumSpanScores $data $total 2

for ($d = 0; $d -le 9; $d++) {
    $baiScores[$d] += $baiCross[$d] * 0.5 + $baiSum[$d] * 0.3
    $shiScores[$d] += $shiCross[$d] * 0.5 + $shiSum[$d] * 0.3
    $geScores[$d] += $geCross[$d] * 0.5 + $geSum[$d] * 0.3
}

$baiTop = $baiScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$shiTop = $shiScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$geTop = $geScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3

$combos = @()
foreach ($b in $baiTop) {
    foreach ($s in $shiTop) {
        foreach ($g in $geTop) {
            $totalVotes = $b.Value + $s.Value + $g.Value
            $combos += @{
                num = "$($b.Key)$($s.Key)$($g.Key)"
                votes = $totalVotes
            }
        }
    }
}

$top5 = $combos | Sort-Object { $_.votes } -Descending | Select-Object -First 5
$pickNum = 1
foreach ($c in $top5) {
    Write-Output "$pickNum. $($c.num) ($($c.votes) votes)"
    $pickNum++
}
