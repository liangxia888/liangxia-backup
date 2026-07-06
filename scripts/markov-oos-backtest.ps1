# Markov Chain OOS Backtest - Check for data leakage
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

Write-Output "=== MARKOV CHAIN OOS BACKTEST ==="
Write-Output "Testing with PROPER out-of-sample methodology"
Write-Output ""

$minTrainSize = 50
$correct = 0
$totalTests = 0

for ($testIdx = $minTrainSize; $testIdx -lt $total - 1; $testIdx++) {
    # Build transition matrices ONLY from data up to testIdx
    $trainData = $data[0..$testIdx]
    $trainTotal = $trainData.Count
    $actual = $data[$testIdx + 1]
    
    # Build order-1 matrices
    $matrices = @()
    for ($pos = 0; $pos -lt 3; $pos++) {
        $matrix = @{}
        for ($i = 0; $i -le 9; $i++) {
            $matrix[$i] = @{}
            for ($j = 0; $j -le 9; $j++) { $matrix[$i][$j] = 0 }
        }
        for ($i = 0; $i -lt $trainTotal - 1; $i++) {
            $from = $trainData[$i].n[$pos]
            $to = $trainData[$i+1].n[$pos]
            $matrix[$from][$to]++
        }
        for ($i = 0; $i -le 9; $i++) {
            $rowSum = 0
            for ($j = 0; $j -le 9; $j++) { $rowSum += $matrix[$i][$j] }
            if ($rowSum -gt 0) {
                for ($j = 0; $j -le 9; $j++) { $matrix[$i][$j] /= $rowSum }
            }
        }
        $matrices += $matrix
    }
    
    # Build order-2 matrices
    $matrices2 = @()
    for ($pos = 0; $pos -lt 3; $pos++) {
        $matrix2 = @{}
        for ($i = 0; $i -lt $trainTotal - 2; $i++) {
            $s1 = $trainData[$i].n[$pos]
            $s2 = $trainData[$i+1].n[$pos]
            $to = $trainData[$i+2].n[$pos]
            $key = "$s1,$s2"
            if (-not $matrix2.ContainsKey($key)) { $matrix2[$key] = @{} }
            if (-not $matrix2[$key].ContainsKey($to)) { $matrix2[$key][$to] = 0 }
            $matrix2[$key][$to]++
        }
        foreach ($key in $matrix2.Keys) {
            $rowSum = 0
            foreach ($to in $matrix2[$key].Keys) { $rowSum += $matrix2[$key][$to] }
            if ($rowSum -gt 0) {
                foreach ($to in $matrix2[$key].Keys) { $matrix2[$key][$to] /= $rowSum }
            }
        }
        $matrices2 += $matrix2
    }
    
    # Predict
    for ($pos = 0; $pos -lt 3; $pos++) {
        $currentState = $trainData[$trainTotal-1].n[$pos]
        $prevState = $trainData[$trainTotal-2].n[$pos]
        
        $scores1 = @{}
        for ($d = 0; $d -le 9; $d++) { $scores1[$d] = 0 }
        if ($matrices[$pos].ContainsKey($currentState)) {
            for ($d = 0; $d -le 9; $d++) { $scores1[$d] = $matrices[$pos][$currentState][$d] }
        }
        
        $scores2 = @{}
        for ($d = 0; $d -le 9; $d++) { $scores2[$d] = 0 }
        $key = "$prevState,$currentState"
        if ($matrices2[$pos].ContainsKey($key)) {
            for ($d = 0; $d -le 9; $d++) {
                if ($matrices2[$pos][$key].ContainsKey($d)) { $scores2[$d] = $matrices2[$pos][$key][$d] }
            }
        }
        
        $combined = @{}
        for ($d = 0; $d -le 9; $d++) { $combined[$d] = $scores1[$d] * 0.6 + $scores2[$d] * 0.4 }
        
        $best = $combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        
        $totalTests++
        if ($best.Key -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "OOS Markov backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}

# Also test pure frequency baseline
Write-Output ""
Write-Output "=== PURE FREQUENCY BASELINE ==="
$freqCorrect = 0
$freqTotal = 0

for ($testIdx = $minTrainSize; $testIdx -lt $total - 1; $testIdx++) {
    $trainData = $data[0..$testIdx]
    $trainTotal = $trainData.Count
    $actual = $data[$testIdx + 1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        # Most frequent digit in training data
        $freq = @{}
        for ($d = 0; $d -le 9; $d++) { $freq[$d] = 0 }
        for ($i = 0; $i -lt $trainTotal; $i++) { $freq[$trainData[$i].n[$pos]]++ }
        $bestFreq = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        
        $freqTotal++
        if ($bestFreq.Key -eq $actual.n[$pos]) { $freqCorrect++ }
    }
}

if ($freqTotal -gt 0) {
    Write-Output "Pure frequency baseline: $freqCorrect / $freqTotal = $([math]::Round($freqCorrect/$freqTotal*100,1))%"
}

# Also test simple last-digit prediction
Write-Output ""
Write-Output "=== LAST DIGIT BASELINE ==="
$lastCorrect = 0
$lastTotal = 0

for ($testIdx = 0; $testIdx -lt $total - 1; $testIdx++) {
    $actual = $data[$testIdx + 1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $lastTotal++
        if ($data[$testIdx].n[$pos] -eq $actual.n[$pos]) { $lastCorrect++ }
    }
}

if ($lastTotal -gt 0) {
    Write-Output "Last digit baseline: $lastCorrect / $lastTotal = $([math]::Round($lastCorrect/$lastTotal*100,1))%"
}

# Also test random baseline
Write-Output ""
Write-Output "=== RANDOM BASELINE ==="
Write-Output "Random baseline: 10.0% (expected)"
