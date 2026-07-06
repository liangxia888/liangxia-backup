# 特征工程预测 - 凉夏进化版8.0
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

# === 1. FEATURE EXTRACTION ===
Write-Output "===== 1. FEATURE EXTRACTION ====="
# Extract features from historical data
function Get-Features($hist, $histTotal, $pos) {
    $features = @{}
    
    # Last digit at this position
    $features["last"] = $hist[$histTotal-1].n[$pos]
    
    # Second last digit
    if ($histTotal -ge 2) {
        $features["last2"] = $hist[$histTotal-2].n[$pos]
    }
    
    # Third last digit
    if ($histTotal -ge 3) {
        $features["last3"] = $hist[$histTotal-3].n[$pos]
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
    
    # Trend (slope of last 5 digits)
    if ($histTotal -ge 5) {
        $n = 5
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0
        for ($k = 0; $k -lt $n; $k++) {
            $x = $k
            $y = $hist[$histTotal-1-$k].n[$pos]
            $sumX += $x; $sumY += $y; $sumXY += ($x * $y); $sumX2 += ($x * $x)
        }
        $denom = $n * $sumX2 - $sumX * $sumX
        if ($denom -ne 0) {
            $features["trend"] = [math]::Round(($n * $sumXY - $sumX * $sumY) / $denom, 2)
        }
    }
    
    return $features
}

# Extract features for all periods
$allFeatures = @()
for ($i = 20; $i -lt $total; $i++) {
    for ($pos = 0; $pos -lt 3; $pos++) {
        $features = Get-Features $data $i $pos
        $features["actual"] = $data[$i].n[$pos]
        $features["pos"] = $pos
        $allFeatures += $features
    }
}

Write-Output "Extracted features for $($all.Count) samples"
Write-Output ""

# === 2. FEATURE IMPORTANCE ===
Write-Output "===== 2. FEATURE IMPORTANCE ====="
# Calculate correlation between features and actual digit
$featureNames = @("last", "last2", "last3", "sum3", "odd5", "big5", "trend")
for ($d = 0; $d -le 9; $d++) { $featureNames += "freq$d"; $featureNames += "gap$d" }

$importance = @{}
foreach ($fname in $featureNames) {
    $importance[$fname] = 0
    $count = 0
    
    foreach ($sample in $allFeatures) {
        if ($sample.ContainsKey($fname) -and $sample.ContainsKey("actual")) {
            $importance[$fname] += [math]::Abs($sample[$fname] - $sample["actual"])
            $count++
        }
    }
    
    if ($count -gt 0) {
        $importance[$fname] = [math]::Round($importance[$fname] / $count, 2)
    }
}

$sortedImportance = $importance.GetEnumerator() | Sort-Object Value | Select-Object -First 10
Write-Output "Top 10 most important features (lower = better):"
foreach ($imp in $sortedImportance) {
    Write-Output ("  {0}: {1}" -f $imp.Key, $imp.Value)
}
Write-Output ""

# === 3. SIMPLE PREDICTION MODEL ===
Write-Output "===== 3. SIMPLE PREDICTION MODEL ==="
# Use feature importance to weight predictions
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $features = Get-Features $hist $histTotal $pos
        
        # Simple prediction: use most frequent digit in last 20 periods
        $bestDigit = 0
        $bestScore = -1
        
        for ($d = 0; $d -le 9; $d++) {
            $score = 0
            
            # Frequency score
            if ($features.ContainsKey("freq$d")) {
                $score += $features["freq$d"] * 2
            }
            
            # Gap score (higher gap = higher score)
            if ($features.ContainsKey("gap$d")) {
                $gap = $features["gap$d"]
                if ($gap -ge 10) {
                    $score += [math]::Min($gap, 20)
                }
            }
            
            # Trend score
            if ($features.ContainsKey("trend")) {
                $trend = $features["trend"]
                if ($trend -gt 0.3 -and $d -gt $features["last"]) {
                    $score += 3
                } elseif ($trend -lt -0.3 -and $d -lt $features["last"]) {
                    $score += 3
                }
            }
            
            if ($score -gt $bestScore) {
                $bestScore = $score
                $bestDigit = $d
            }
        }
        
        $totalTests++
        if ($bestDigit -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (feature engineering): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 4. CURRENT PREDICTION ===
Write-Output "===== 4. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $features = Get-Features $data $total $pos
    
    $bestDigit = 0
    $bestScore = -1
    
    for ($d = 0; $d -le 9; $d++) {
        $score = 0
        
        # Frequency score
        if ($features.ContainsKey("freq$d")) {
            $score += $features["freq$d"] * 2
        }
        
        # Gap score
        if ($features.ContainsKey("gap$d")) {
            $gap = $features["gap$d"]
            if ($gap -ge 10) {
                $score += [math]::Min($gap, 20)
            }
        }
        
        # Trend score
        if ($features.ContainsKey("trend")) {
            $trend = $features["trend"]
            if ($trend -gt 0.3 -and $d -gt $features["last"]) {
                $score += 3
            } elseif ($trend -lt -0.3 -and $d -lt $features["last"]) {
                $score += 3
            }
        }
        
        if ($score -gt $bestScore) {
            $bestScore = $score
            $bestDigit = $d
        }
    }
    
    Write-Output ("  {0}: {1} (score={2})" -f $posNames[$pos], $bestDigit, $bestScore)
}
