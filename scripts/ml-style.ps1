# 机器学习风格预测模型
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

Write-Output "=== MACHINE LEARNING STYLE MODEL ==="
Write-Output ""

# Feature engineering
function Get-Features($hist, $histTotal, $pos) {
    $features = @{}
    
    # Last 5 digits at this position
    for ($i = 0; $i -lt 5; $i++) {
        $idx = $histTotal - 1 - $i
        if ($idx -ge 0) {
            $features["last$i"] = $hist[$idx].n[$pos]
        }
    }
    
    # Frequency of each digit in last 20 periods
    $freq = @{}
    for ($d = 0; $d -le 9; $d++) { $freq[$d] = 0 }
    for ($i = [math]::Max(0, $histTotal-20); $i -lt $histTotal; $i++) {
        $freq[$hist[$i].n[$pos]]++
    }
    foreach ($d in $freq.Keys) {
        $features["freq$d"] = $freq[$d]
    }
    
    # Gap since last appearance of each digit
    for ($d = 0; $d -le 9; $d++) {
        $lastSeen = -1
        for ($i = $histTotal-1; $i -ge [math]::Max(0, $histTotal-30); $i--) {
            if ($hist[$i].n[$pos] -eq $d) { $lastSeen = $i; break }
        }
        $features["gap$d"] = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 30 }
    }
    
    # Sum of last 3 digits
    $sum3 = 0
    for ($i = 0; $i -lt 3; $i++) {
        $idx = $histTotal - 1 - $i
        if ($idx -ge 0) {
            $sum3 += $hist[$idx].n[$pos]
        }
    }
    $features["sum3"] = $sum3
    
    # Odd count in last 5
    $oddCount = 0
    for ($i = 0; $i -lt 5; $i++) {
        $idx = $histTotal - 1 - $i
        if ($idx -ge 0 -and $hist[$idx].n[$pos] % 2 -eq 1) {
            $oddCount++
        }
    }
    $features["odd5"] = $oddCount
    
    # Big count in last 5
    $bigCount = 0
    for ($i = 0; $i -lt 5; $i++) {
        $idx = $histTotal - 1 - $i
        if ($idx -ge 0 -and $hist[$idx].n[$pos] -ge 5) {
            $bigCount++
        }
    }
    $features["big5"] = $bigCount
    
    return $features
}

# Simple weighted prediction
function Predict-Digit($features, $pos) {
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    # Score based on frequency
    for ($d = 0; $d -le 9; $d++) {
        $scores[$d] += $features["freq$d"] * 2
    }
    
    # Score based on gap (higher gap = higher score, but capped)
    for ($d = 0; $d -le 9; $d++) {
        $gap = $features["gap$d"]
        if ($gap -ge 10) {
            $scores[$d] += [math]::Min($gap, 20)
        }
    }
    
    # Score based on trend (if last 3 are increasing, prefer higher digits)
    $last3 = @($features["last0"], $features["last1"], $features["last2"])
    if ($last3[0] -gt $last3[1] -and $last3[1] -gt $last3[2]) {
        # Decreasing trend, prefer lower digits
        for ($d = 0; $d -le 4; $d++) { $scores[$d] += 3 }
    } elseif ($last3[0] -lt $last3[1] -and $last3[1] -lt $last3[2]) {
        # Increasing trend, prefer higher digits
        for ($d = 5; $d -le 9; $d++) { $scores[$d] += 3 }
    }
    
    # Score based on odd/even balance
    if ($features["odd5"] -gt 3) {
        # Too many odd, prefer even
        for ($d = 0; $d -le 9; $d += 2) { $scores[$d] += 2 }
    } elseif ($features["odd5"] -lt 2) {
        # Too few odd, prefer odd
        for ($d = 1; $d -le 9; $d += 2) { $scores[$d] += 2 }
    }
    
    # Score based on big/small balance
    if ($features["big5"] -gt 3) {
        # Too many big, prefer small
        for ($d = 0; $d -le 4; $d++) { $scores[$d] += 2 }
    } elseif ($features["big5"] -lt 2) {
        # Too few big, prefer big
        for ($d = 5; $d -le 9; $d++) { $scores[$d] += 2 }
    }
    
    # Return digit with highest score
    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    return $best.Key
}

# Backtest
Write-Output "BACKTESTING..."
$correct = 0
$totalTests = 0
$minHistory = 30

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $features = Get-Features $hist $histTotal $pos
        $pred = Predict-Digit $features $pos
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($pred -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# Current prediction
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $features = Get-Features $data $total $pos
    $pred = Predict-Digit $features $pos
    Write-Output ("  {0}: {1}" -f $posNames[$pos], $pred)
}
