# 特征工程预测 - 凉夏进化版30.0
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

Write-Output "=== FEATURE ENGINEERING PREDICTION ==="
Write-Output ""

# Define feature extraction function
function Get-Features($hist, $histTotal, $pos) {
    $features = @{}
    
    if ($histTotal -lt 5) { return $features }
    
    $digit = $hist[$histTotal-1].n[$pos]
    
    # Feature 1: Current digit
    $features["current"] = $digit
    
    # Feature 2: Last 3 digits
    $features["last1"] = $hist[$histTotal-2].n[$pos]
    $features["last2"] = $hist[$histTotal-3].n[$pos]
    $features["last3"] = $hist[$histTotal-4].n[$pos]
    
    # Feature 3: Sum of last 3 digits
    $features["sum3"] = $hist[$histTotal-2].n[$pos] + $hist[$histTotal-3].n[$pos] + $hist[$histTotal-4].n[$pos]
    
    # Feature 4: Average of last 3 digits
    $features["avg3"] = $features["sum3"] / 3
    
    # Feature 5: Max of last 3 digits
    $features["max3"] = [math]::Max($hist[$histTotal-2].n[$pos], [math]::Max($hist[$histTotal-3].n[$pos], $hist[$histTotal-4].n[$pos]))
    
    # Feature 6: Min of last 3 digits
    $features["min3"] = [math]::Min($hist[$histTotal-2].n[$pos], [math]::Min($hist[$histTotal-3].n[$pos], $hist[$histTotal-4].n[$pos]))
    
    # Feature 7: Range of last 3 digits
    $features["range3"] = $features["max3"] - $features["min3"]
    
    # Feature 8: Is even
    $features["isEven"] = if ($digit % 2 -eq 0) { 1 } else { 0 }
    
    # Feature 9: Is big (>=5)
    $features["isBig"] = if ($digit -ge 5) { 1 } else { 0 }
    
    # Feature 10: Distance from previous
    $features["dist1"] = $digit - $hist[$histTotal-2].n[$pos]
    
    # Feature 11: Distance from 2 periods ago
    $features["dist2"] = $digit - $hist[$histTotal-3].n[$pos]
    
    # Feature 12: Frequency in last 10 periods
    $count10 = 0
    for ($i = [math]::Max(0, $histTotal-10); $i -lt $histTotal; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) { $count10++ }
    }
    $features["freq10"] = $count10
    
    # Feature 13: Gap since last occurrence
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
        if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
    }
    $features["gap"] = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    
    # Feature 14: Sum of all positions
    $features["sumAll"] = $hist[$histTotal-1].n[0] + $hist[$histTotal-1].n[1] + $hist[$histTotal-1].n[2]
    
    # Feature 15: Span
    $features["span"] = ($hist[$histTotal-1].n | Measure-Object -Maximum).Maximum - ($hist[$histTotal-1].n | Measure-Object -Minimum).Minimum
    
    return $features
}

# Build training data
Write-Output "Building training data..."

$trainingData = @()
$minHistory = 20

for ($i = $minHistory; $i -lt $total - 1; $i++) {
    $hist = $data[0..$i]
    $actual = $data[$i + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $features = Get-Features $hist $histTotal $pos
        $features["target"] = $actual.n[$pos]
        $features["position"] = $pos
        $trainingData += $features
    }
}

Write-Output "Training data size: $($trainingData.Count)"
Write-Output ""

# Simple linear regression for each position
Write-Output "Training simple linear models..."

$models = @{}

for ($pos = 0; $pos -lt 3; $pos++) {
    $posData = $trainingData | Where-Object { $_.position -eq $pos }
    
    # Calculate feature correlations with target
    $correlations = @{}
    $featureNames = @("current", "last1", "last2", "last3", "sum3", "avg3", "max3", "min3", "range3", "isEven", "isBig", "dist1", "dist2", "freq10", "gap", "sumAll", "span")
    
    foreach ($fn in $featureNames) {
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0; $sumY2 = 0; $n = 0
        
        foreach ($sample in $posData) {
            if ($sample.ContainsKey($fn) -and $sample.ContainsKey("target")) {
                $x = [double]$sample[$fn]
                $y = [double]$sample["target"]
                $sumX += $x; $sumY += $y; $sumXY += $x*$y; $sumX2 += $x*$x; $sumY2 += $y*$y; $n++
            }
        }
        
        if ($n -gt 1) {
            $numerator = $n * $sumXY - $sumX * $sumY
            $denominator = [math]::Sqrt(($n * $sumX2 - $sumX * $sumX) * ($n * $sumY2 - $sumY * $sumY))
            if ($denominator -ne 0) {
                $correlations[$fn] = $numerator / $denominator
            } else {
                $correlations[$fn] = 0
            }
        }
    }
    
    $models[$pos] = $correlations
    Write-Output "Position $pos correlations:"
    $correlations.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5 | ForEach-Object {
        Write-Output "  $($_.Key): $([math]::Round($_.Value, 3))"
    }
    Write-Output ""
}

# Backtest feature-based prediction
Write-Output "Backtesting feature-based prediction..."

$correct = 0
$totalTests = 0

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $features = Get-Features $hist $histTotal $pos
        $correlations = $models[$pos]
        
        # Score each digit based on feature correlations
        $scores = @{}
        for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
        
        foreach ($fn in $correlations.Keys) {
            if ($features.ContainsKey($fn)) {
                $corr = $correlations[$fn]
                $value = $features[$fn]
                
                # Simple scoring: digits closer to feature value * correlation
                for ($d = 0; $d -le 9; $d++) {
                    $distance = [math]::Abs($d - $value)
                    $scores[$d] += (1 / (1 + $distance)) * $corr
                }
            }
        }
        
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        
        $totalTests++
        if ($predNum -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Feature-based prediction backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# Current prediction
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Feature-based predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $features = Get-Features $data $total $pos
    $correlations = $models[$pos]
    
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    foreach ($fn in $correlations.Keys) {
        if ($features.ContainsKey($fn)) {
            $corr = $correlations[$fn]
            $value = $features[$fn]
            
            for ($d = 0; $d -le 9; $d++) {
                $distance = [math]::Abs($d - $value)
                $scores[$d] += (1 / (1 + $distance)) * $corr
            }
        }
    }
    
    $sorted = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
    Write-Output "  $($posNames[$pos]): $topStr"
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiScores = @{}; $shiScores = @{}; $geScores = @{}
for ($d = 0; $d -le 9; $d++) { $baiScores[$d] = 0; $shiScores[$d] = 0; $geScores[$d] = 0 }

for ($pos = 0; $pos -lt 3; $pos++) {
    $features = Get-Features $data $total $pos
    $correlations = $models[$pos]
    
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    foreach ($fn in $correlations.Keys) {
        if ($features.ContainsKey($fn)) {
            $corr = $correlations[$fn]
            $value = $features[$fn]
            
            for ($d = 0; $d -le 9; $d++) {
                $distance = [math]::Abs($d - $value)
                $scores[$d] += (1 / (1 + $distance)) * $corr
            }
        }
    }
    
    if ($pos -eq 0) { $baiScores = $scores }
    if ($pos -eq 1) { $shiScores = $scores }
    if ($pos -eq 2) { $geScores = $scores }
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
