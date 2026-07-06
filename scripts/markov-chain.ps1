# 马尔可夫链预测 - 凉夏进化版31.0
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

Write-Output "=== MARKOV CHAIN PREDICTION ==="
Write-Output ""

# Build transition matrices for each position
Write-Output "Building transition matrices..."

$transMatrices = @{}

for ($pos = 0; $pos -lt 3; $pos++) {
    $matrix = @{}
    for ($i = 0; $i -le 9; $i++) {
        $matrix[$i] = @{}
        for ($j = 0; $j -le 9; $j++) {
            $matrix[$i][$j] = 0
        }
    }
    
    for ($i = 0; $i -lt $total - 1; $i++) {
        $from = $data[$i].n[$pos]
        $to = $data[$i+1].n[$pos]
        $matrix[$from][$to]++
    }
    
    # Normalize to probabilities
    for ($i = 0; $i -le 9; $i++) {
        $rowSum = 0
        for ($j = 0; $j -le 9; $j++) { $rowSum += $matrix[$i][$j] }
        if ($rowSum -gt 0) {
            for ($j = 0; $j -le 9; $j++) { $matrix[$i][$j] /= $rowSum }
        }
    }
    
    $transMatrices[$pos] = $matrix
}

# Display top transitions
for ($pos = 0; $pos -lt 3; $pos++) {
    Write-Output "Position $pos top transitions:"
    $matrix = $transMatrices[$pos]
    for ($i = 0; $i -le 9; $i++) {
        $topTrans = $matrix[$i].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        if ($topTrans.Value -gt 0.1) {
            Write-Output "  $i -> $($topTrans.Key) ($([math]::Round($topTrans.Value * 100, 1))%)"
        }
    }
    Write-Output ""
}

# Build higher-order Markov chains (order 2)
Write-Output "Building order-2 transition matrices..."

$transMatrices2 = @{}

for ($pos = 0; $pos -lt 3; $pos++) {
    $matrix2 = @{}
    
    for ($i = 0; $i -lt $total - 2; $i++) {
        $state1 = $data[$i].n[$pos]
        $state2 = $data[$i+1].n[$pos]
        $to = $data[$i+2].n[$pos]
        
        $key = "$state1,$state2"
        if (-not $matrix2.ContainsKey($key)) { $matrix2[$key] = @{} }
        if (-not $matrix2[$key].ContainsKey($to)) { $matrix2[$key][$to] = 0 }
        $matrix2[$key][$to]++
    }
    
    # Normalize
    foreach ($key in $matrix2.Keys) {
        $rowSum = 0
        foreach ($to in $matrix2[$key].Keys) { $rowSum += $matrix2[$key][$to] }
        if ($rowSum -gt 0) {
            foreach ($to in $matrix2[$key].Keys) { $matrix2[$key][$to] /= $rowSum }
        }
    }
    
    $transMatrices2[$pos] = $matrix2
}

# Backtest Markov chain prediction
Write-Output "Backtesting Markov chain prediction..."

$correct = 0
$totalTests = 0
$minHistory = 10

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $currentState = $hist[$histTotal-1].n[$pos]
        $prevState = $hist[$histTotal-2].n[$pos]
        
        # Order-1 Markov prediction
        $scores1 = @{}
        for ($d = 0; $d -le 9; $d++) { $scores1[$d] = 0 }
        
        $matrix = $transMatrices[$pos]
        if ($matrix.ContainsKey($currentState)) {
            for ($d = 0; $d -le 9; $d++) {
                $scores1[$d] = $matrix[$currentState][$d]
            }
        }
        
        # Order-2 Markov prediction
        $scores2 = @{}
        for ($d = 0; $d -le 9; $d++) { $scores2[$d] = 0 }
        
        $key = "$prevState,$currentState"
        $matrix2 = $transMatrices2[$pos]
        if ($matrix2.ContainsKey($key)) {
            for ($d = 0; $d -le 9; $d++) {
                if ($matrix2[$key].ContainsKey($d)) {
                    $scores2[$d] = $matrix2[$key][$d]
                }
            }
        }
        
        # Combine scores (weighted average)
        $combined = @{}
        for ($d = 0; $d -le 9; $d++) {
            $combined[$d] = $scores1[$d] * 0.6 + $scores2[$d] * 0.4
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
    Write-Output "Markov chain prediction backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# Current prediction
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Markov chain predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $currentState = $last.n[$pos]
    $prevState = $data[$total-2].n[$pos]
    
    # Order-1 Markov prediction
    $scores1 = @{}
    for ($d = 0; $d -le 9; $d++) { $scores1[$d] = 0 }
    
    $matrix = $transMatrices[$pos]
    if ($matrix.ContainsKey($currentState)) {
        for ($d = 0; $d -le 9; $d++) {
            $scores1[$d] = $matrix[$currentState][$d]
        }
    }
    
    # Order-2 Markov prediction
    $scores2 = @{}
    for ($d = 0; $d -le 9; $d++) { $scores2[$d] = 0 }
    
    $key = "$prevState,$currentState"
    $matrix2 = $transMatrices2[$pos]
    if ($matrix2.ContainsKey($key)) {
        for ($d = 0; $d -le 9; $d++) {
            if ($matrix2[$key].ContainsKey($d)) {
                $scores2[$d] = $matrix2[$key][$d]
            }
        }
    }
    
    # Combine scores
    $combined = @{}
    for ($d = 0; $d -le 9; $d++) {
        $combined[$d] = $scores1[$d] * 0.6 + $scores2[$d] * 0.4
    }
    
    $sorted = $combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key):$([math]::Round($_.Value, 3))" }) -join ", "
    Write-Output "  $($posNames[$pos]): $topStr"
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiScores = @{}; $shiScores = @{}; $geScores = @{}
for ($d = 0; $d -le 9; $d++) { $baiScores[$d] = 0; $shiScores[$d] = 0; $geScores[$d] = 0 }

for ($pos = 0; $pos -lt 3; $pos++) {
    $currentState = $last.n[$pos]
    $prevState = $data[$total-2].n[$pos]
    
    $scores1 = @{}
    for ($d = 0; $d -le 9; $d++) { $scores1[$d] = 0 }
    
    $matrix = $transMatrices[$pos]
    if ($matrix.ContainsKey($currentState)) {
        for ($d = 0; $d -le 9; $d++) {
            $scores1[$d] = $matrix[$currentState][$d]
        }
    }
    
    $scores2 = @{}
    for ($d = 0; $d -le 9; $d++) { $scores2[$d] = 0 }
    
    $key = "$prevState,$currentState"
    $matrix2 = $transMatrices2[$pos]
    if ($matrix2.ContainsKey($key)) {
        for ($d = 0; $d -le 9; $d++) {
            if ($matrix2[$key].ContainsKey($d)) {
                $scores2[$d] = $matrix2[$key][$d]
            }
        }
    }
    
    $combined = @{}
    for ($d = 0; $d -le 9; $d++) {
        $combined[$d] = $scores1[$d] * 0.6 + $scores2[$d] * 0.4
    }
    
    if ($pos -eq 0) { $baiScores = $combined }
    if ($pos -eq 1) { $shiScores = $combined }
    if ($pos -eq 2) { $geScores = $combined }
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
    Write-Output "$pickNum. $($c.num) ($([math]::Round($c.votes, 3)) votes)"
    $pickNum++
}
