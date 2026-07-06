# 终极优化v3 - 凉夏进化版17.0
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

Write-Output "=== ULTIMATE OPTIMIZATION V3 ==="
Write-Output ""

# === 1. ENSEMBLE OF ALL OPTIMIZED MODELS ===
Write-Output "===== 1. ENSEMBLE OF ALL OPTIMIZED MODELS ==="
# Combine all optimized models

# Model 1: Global optimized weights
$globalWeights = @{
    freq = 0.18
    trans = 0.56
    hot = 0.66
    cold = 0.44
    posfreq = 0.95
}

# Model 2: Position-specific optimized weights
$posWeights = @{
    Bai = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    Shi = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}
    Ge = @{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63}
}

# Model 3: Dynamic optimized weights
$dynamicWeights = @{
    Bai = @{freq=0.61; trans=0.58; hot=0.78; cold=0.2; posfreq=0.31}
    Shi = @{freq=0.04; trans=0.45; hot=0.7; cold=0.73; posfreq=0.63}
    Ge = @{freq=0.02; trans=0.62; hot=0.12; cold=0.18; posfreq=0.5}
}

# Define prediction function
function Get-Prediction($hist, $histTotal, $lastHist, $pos, $weights) {
    $digit = $lastHist.n[$pos]
    
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    # Frequency score
    $distSeq = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) {
            $distSeq += ($hist[$i+1].n[$pos] - $digit)
        }
    }
    if ($distSeq.Count -ge 3) {
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        foreach ($d in $freq.Keys) {
            $nextNum = $digit + $d
            if ($nextNum -ge 0 -and $nextNum -le 9) {
                $scores[$nextNum] += $freq[$d] * $weights.freq
            }
        }
    }
    
    # Transition score
    $transPattern = @{
        0 = @{2=5; 4=2; 7=4; 8=5}
        1 = @{2=7; 1=0; 8=1; 9=2}
        2 = @{7=4; 6=0; 4=3; 3=2}
    }
    if ($transPattern[$pos].ContainsKey($digit)) {
        $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans
    }
    
    # Hot number score
    $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) { $count++ }
    }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
        $scores[$hotTrans[$digit]] += 5 * $weights.hot
    }
    
    # Cold number score
    $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
        if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
    }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
        $scores[$coldTrans[$digit]] += 4 * $weights.cold
    }
    
    # Position frequency score
    $posFreq = @{
        0 = @{2=23; 4=20; 6=16; 5=16; 0=14}
        1 = @{1=22; 8=18; 2=16; 6=15; 0=15}
        2 = @{4=20; 2=19; 6=17; 0=16; 7=16}
    }
    foreach ($d in $posFreq[$pos].Keys) {
        $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq
    }
    
    return $scores
}

# Backtest ensemble
Write-Output "Backtesting ensemble..."
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        
        # Get predictions from all models
        $scores1 = Get-Prediction $hist $histTotal $lastHist $pos $globalWeights
        $scores2 = Get-Prediction $hist $histTotal $lastHist $pos $posWeights[$pn]
        $scores3 = Get-Prediction $hist $histTotal $lastHist $pos $dynamicWeights[$pn]
        
        # Combine scores
        $ensembleScores = @{}
        for ($d = 0; $d -le 9; $d++) {
            $ensembleScores[$d] = $scores1[$d] * 0.3 + $scores2[$d] * 0.4 + $scores3[$d] * 0.3
        }
        
        # Get best prediction
        $best = $ensembleScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        
        $totalTests++
        if ($predNum -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Ensemble backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 2. CURRENT PREDICTION ===
Write-Output "===== 2. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Ensemble predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    
    # Get predictions from all models
    $scores1 = Get-Prediction $data $total $last $pos $globalWeights
    $scores2 = Get-Prediction $data $total $last $pos $posWeights[$pn]
    $scores3 = Get-Prediction $data $total $last $pos $dynamicWeights[$pn]
    
    # Combine scores
    $ensembleScores = @{}
    for ($d = 0; $d -le 9; $d++) {
        $ensembleScores[$d] = $scores1[$d] * 0.3 + $scores2[$d] * 0.4 + $scores3[$d] * 0.3
    }
    
    # Get top 3 predictions
    $sorted = $ensembleScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $topStr)
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiScores = @{}
$shiScores = @{}
$geScores = @{}
for ($d = 0; $d -le 9; $d++) { $baiScores[$d] = 0; $shiScores[$d] = 0; $geScores[$d] = 0 }

# Get predictions from all models
$baiScores1 = Get-Prediction $data $total $last 0 $globalWeights
$baiScores2 = Get-Prediction $data $total $last 0 $posWeights.Bai
$baiScores3 = Get-Prediction $data $total $last 0 $dynamicWeights.Bai

$shiScores1 = Get-Prediction $data $total $last 1 $globalWeights
$shiScores2 = Get-Prediction $data $total $last 1 $posWeights.Shi
$shiScores3 = Get-Prediction $data $total $last 1 $dynamicWeights.Shi

$geScores1 = Get-Prediction $data $total $last 2 $globalWeights
$geScores2 = Get-Prediction $data $total $last 2 $posWeights.Ge
$geScores3 = Get-Prediction $data $total $last 2 $dynamicWeights.Ge

for ($d = 0; $d -le 9; $d++) {
    $baiScores[$d] = $baiScores1[$d] * 0.3 + $baiScores2[$d] * 0.4 + $baiScores3[$d] * 0.3
    $shiScores[$d] = $shiScores1[$d] * 0.3 + $shiScores2[$d] * 0.4 + $shiScores3[$d] * 0.3
    $geScores[$d] = $geScores1[$d] * 0.3 + $geScores2[$d] * 0.4 + $geScores3[$d] * 0.3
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
