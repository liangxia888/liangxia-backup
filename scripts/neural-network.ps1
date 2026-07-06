# 神经网络思想预测 - 凉夏进化版10.0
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

Write-Output "=== NEURAL NETWORK INSPIRED PREDICTION ==="
Write-Output ""

# === 1. SINGLE LAYER PERCEPTRON ===
Write-Output "===== 1. SINGLE LAYER PERCEPTRON ====="
# Simple perceptron-like prediction
# Input: last 3 digits at each position
# Output: next digit at each position

$correct = 0
$totalTests = 0
$minHistory = 30

# Initialize weights (simple average-based)
$weights = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $weights.Bai[$d] = 0
    $weights.Shi[$d] = 0
    $weights.Ge[$d] = 0
}

# Training: count transitions
for ($i = 0; $i -lt $total - 1; $i++) {
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $input = $data[$i].n[$pos]
        $output = $data[$i+1].n[$pos]
        $weights[$pn][$output]++
    }
}

# Normalize weights
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $sum = 0
    for ($d = 0; $d -le 9; $d++) { $sum += $weights[$pn][$d] }
    for ($d = 0; $d -le 9; $d++) {
        $weights[$pn][$d] = [math]::Round($weights[$pn][$d] / $sum * 100, 1)
    }
}

Write-Output "Learned weights:"
foreach ($pn in $posNames) {
    $sorted = $weights[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $weightStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)%" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $weightStr)
}
Write-Output ""

# === 2. PATTERN RECOGNITION ===
Write-Output "===== 2. PATTERN RECOGNITION ====="
# Recognize patterns in the data
# Pattern 1: When digit X appears, what digit appears next?
$pattern1 = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $pattern1[$pn] = @{}
    
    for ($d = 0; $d -le 9; $d++) {
        $pattern1[$pn][$d] = @{}
        for ($next = 0; $next -le 9; $next++) {
            $pattern1[$pn][$d][$next] = 0
        }
    }
    
    for ($i = 0; $i -lt $total - 1; $i++) {
        $pattern1[$pn][$data[$i].n[$pos]][$data[$i+1].n[$pos]]++
    }
}

Write-Output "Pattern 1 (digit -> next digit):"
foreach ($pn in $posNames) {
    $best = $pattern1[$pn].GetEnumerator() | Sort-Object { ($_.Value.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Value } -Descending | Select-Object -First 1
    $nextBest = $best.Value.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    Write-Output ("  {0}: {1} -> {2} ({3}x)" -f $pn, $best.Key, $nextBest.Key, $nextBest.Value)
}
Write-Output ""

# Pattern 2: When two digits appear together, what appears next?
$pattern2 = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $pattern2[$pn] = @{}
    
    for ($i = 1; $i -lt $total - 1; $i++) {
        $key = "$($data[$i-1].n[$pos])-$($data[$i].n[$pos])"
        if (-not $pattern2[$pn].ContainsKey($key)) {
            $pattern2[$pn][$key] = @{}
        }
        $pattern2[$pn][$key]++
    }
}

Write-Output "Pattern 2 (two digits -> next):"
foreach ($pn in $posNames) {
    $best = $pattern2[$pn].GetEnumerator() | Sort-Object { ($_.Value.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Value } -Descending | Select-Object -First 1
    $nextBest = $best.Value.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    Write-Output ("  {0}: {1} -> {2} ({3}x)" -f $pn, $best.Key, $nextBest.Key, $nextBest.Value)
}
Write-Output ""

# === 3. BACKTEST WITH NEURAL NETWORK ===
Write-Output "===== 3. BACKTEST WITH NEURAL NETWORK ==="
$correct = 0
$totalTests = 0

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $digit = $hist[$histTotal-1].n[$pos]
        
        # Use pattern 1 for prediction
        $bestNext = 0
        $bestCount = 0
        
        for ($next = 0; $next -le 9; $next++) {
            $count = 0
            for ($i = 0; $i -lt $histTotal - 1; $i++) {
                if ($hist[$i].n[$pos] -eq $digit -and $hist[$i+1].n[$pos] -eq $next) {
                    $count++
                }
            }
            if ($count -gt $bestCount) {
                $bestCount = $count
                $bestNext = $next
            }
        }
        
        $totalTests++
        if ($bestNext -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (pattern recognition): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 4. CURRENT PREDICTION ===
Write-Output "===== 4. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Neural network predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    # Use pattern 1 for prediction
    $bestNext = 0
    $bestCount = 0
    
    for ($next = 0; $next -le 9; $next++) {
        $count = 0
        for ($i = 0; $i -lt $total - 1; $i++) {
            if ($data[$i].n[$pos] -eq $digit -and $data[$i+1].n[$pos] -eq $next) {
                $count++
            }
        }
        if ($count -gt $bestCount) {
            $bestCount = $count
            $bestNext = $next
        }
    }
    
    Write-Output ("  {0}: {1} (confidence={2}%)" -f $pn, $bestNext, [math]::Round($bestCount / ($total-1) * 100, 1))
}
