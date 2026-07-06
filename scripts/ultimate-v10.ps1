# 终极优化v10 - 凉夏进化版24.0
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

Write-Output "=== ULTIMATE OPTIMIZATION V10 ==="
Write-Output ""

# === 1. HYBRID ENSEMBLE ===
Write-Output "===== 1. HYBRID ENSEMBLE ==="
# Combine multiple ensemble strategies

# Define base models
$baseModels = @(
    @{name="Global"; weights=@{freq=0.18; trans=0.56; hot=0.66; cold=0.44; posfreq=0.95}},
    @{name="PosBai"; weights=@{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}},
    @{name="PosShi"; weights=@{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}},
    @{name="PosGe"; weights=@{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63}},
    @{name="DynBai"; weights=@{freq=0.61; trans=0.58; hot=0.78; cold=0.2; posfreq=0.31}},
    @{name="DynShi"; weights=@{freq=0.04; trans=0.45; hot=0.7; cold=0.73; posfreq=0.63}},
    @{name="DynGe"; weights=@{freq=0.02; trans=0.62; hot=0.12; cold=0.18; posfreq=0.5}}
)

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

# Backtest hybrid ensemble
Write-Output "Backtesting hybrid ensemble..."
$correct = 0
$totalTests = 0
$minHistory = 50
$windowSize = 30

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        
        # Calculate model weights based on recent performance
        $modelWeights = @{}
        foreach ($model in $baseModels) {
            $modelWeights[$model.name] = 1.0 / $baseModels.Count
        }
        
        # Update weights based on recent accuracy
        if ($testIdx -ge $windowSize) {
            $windowStart = $testIdx - $windowSize
            $windowEnd = $testIdx
            
            foreach ($model in $baseModels) {
                $correctCount = 0
                $totalCount = 0
                
                for ($i = $windowStart; $i -lt $windowEnd; $i++) {
                    $wHist = $data[0..$i]
                    $wActual = $data[$i + 1]
                    $wHistTotal = $wHist.Count
                    $wLastHist = $wHist[$wHistTotal-1]
                    
                    $scores = Get-Prediction $wHist $wHistTotal $wLastHist $pos $model.weights
                    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
                    
                    $totalCount++
                    if ($best.Key -eq $wActual.n[$pos]) {
                        $correctCount++
                    }
                }
                
                if ($totalCount -gt 0) {
                    $modelWeights[$model.name] = $correctCount / $totalCount
                }
            }
        }
        
        # Get predictions from all base models
        $modelPredictions = @()
        foreach ($model in $baseModels) {
            $scores = Get-Prediction $hist $histTotal $lastHist $pos $model.weights
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $modelPredictions += @{
                name = $model.name
                prediction = $best.Key
                confidence = $best.Value
            }
        }
        
        # Hybrid ensemble: combine multiple strategies
        $hybridScores = @{}
        for ($d = 0; $d -le 9; $d++) { $hybridScores[$d] = 0 }
        
        # Strategy 1: Weighted average
        foreach ($pred in $modelPredictions) {
            $weight = $modelWeights[$pred.name]
            if ($pred.name -like "*$pn*") { $weight *= 2.0 }
            $hybridScores[$pred.prediction] += $weight * $pred.confidence * 0.4
        }
        
        # Strategy 2: Top-k voting
        $topK = 3
        $sortedPreds = $modelPredictions | Sort-Object { $_.confidence } -Descending | Select-Object -First $topK
        foreach ($pred in $sortedPreds) {
            $weight = $modelWeights[$pred.name]
            if ($pred.name -like "*$pn*") { $weight *= 2.0 }
            $hybridScores[$pred.prediction] += $weight * 0.3
        }
        
        # Strategy 3: Confidence weighting
        $maxConfidence = ($modelPredictions | ForEach-Object { $_.confidence } | Measure-Object -Maximum).Maximum
        if ($maxConfidence -gt 0) {
            foreach ($pred in $modelPredictions) {
                $confidence = $pred.confidence / $maxConfidence
                $weight = $modelWeights[$pred.name]
                if ($pred.name -like "*$pn*") { $weight *= 2.0 }
                $hybridScores[$pred.prediction] += $confidence * $weight * 0.3
            }
        }
        
        # Get best prediction
        $best = $hybridScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        
        $totalTests++
        if ($predNum -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Hybrid ensemble backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 2. CURRENT PREDICTION ===
Write-Output "===== 2. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Hybrid ensemble predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    
    # Calculate model weights based on recent performance
    $modelWeights = @{}
    foreach ($model in $baseModels) {
        $modelWeights[$model.name] = 1.0 / $baseModels.Count
    }
    
    # Update weights based on recent accuracy
    $windowStart = $total - $windowSize
    $windowEnd = $total
    
    foreach ($model in $baseModels) {
        $correctCount = 0
        $totalCount = 0
        
        for ($i = $windowStart; $i -lt $windowEnd; $i++) {
            $wHist = $data[0..$i]
            $wActual = $data[$i + 1]
            $wHistTotal = $wHist.Count
            $wLastHist = $wHist[$wHistTotal-1]
            
            $scores = Get-Prediction $wHist $wHistTotal $wLastHist $pos $model.weights
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            
            $totalCount++
            if ($best.Key -eq $wActual.n[$pos]) {
                $correctCount++
            }
        }
        
        if ($totalCount -gt 0) {
            $modelWeights[$model.name] = $correctCount / $totalCount
        }
    }
    
    # Get predictions from all base models
    $modelPredictions = @()
    foreach ($model in $baseModels) {
        $scores = Get-Prediction $data $total $last $pos $model.weights
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $modelPredictions += @{
            name = $model.name
            prediction = $best.Key
            confidence = $best.Value
        }
    }
    
    # Hybrid ensemble: combine multiple strategies
    $hybridScores = @{}
    for ($d = 0; $d -le 9; $d++) { $hybridScores[$d] = 0 }
    
    # Strategy 1: Weighted average
    foreach ($pred in $modelPredictions) {
        $weight = $modelWeights[$pred.name]
        if ($pred.name -like "*$pn*") { $weight *= 2.0 }
        $hybridScores[$pred.prediction] += $weight * $pred.confidence * 0.4
    }
    
    # Strategy 2: Top-k voting
    $topK = 3
    $sortedPreds = $modelPredictions | Sort-Object { $_.confidence } -Descending | Select-Object -First $topK
    foreach ($pred in $sortedPreds) {
        $weight = $modelWeights[$pred.name]
        if ($pred.name -like "*$pn*") { $weight *= 2.0 }
        $hybridScores[$pred.prediction] += $weight * 0.3
    }
    
    # Strategy 3: Confidence weighting
    $maxConfidence = ($modelPredictions | ForEach-Object { $_.confidence } | Measure-Object -Maximum).Maximum
    if ($maxConfidence -gt 0) {
        foreach ($pred in $modelPredictions) {
            $confidence = $pred.confidence / $maxConfidence
            $weight = $modelWeights[$pred.name]
            if ($pred.name -like "*$pn*") { $weight *= 2.0 }
            $hybridScores[$pred.prediction] += $confidence * $weight * 0.3
        }
    }
    
    # Get top 3 predictions
    $sorted = $hybridScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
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

foreach ($model in $baseModels) {
    $baiPred = Get-Prediction $data $total $last 0 $model.weights
    $shiPred = Get-Prediction $data $total $last 1 $model.weights
    $gePred = Get-Prediction $data $total $last 2 $model.weights
    
    $baiWeight = if ($model.name -like "*Bai*") { 2.0 } else { 1.0 }
    $shiWeight = if ($model.name -like "*Shi*") { 2.0 } else { 1.0 }
    $geWeight = if ($model.name -like "*Ge*") { 2.0 } else { 1.0 }
    
    foreach ($d in $baiPred.Keys) { $baiScores[$d] += $baiPred[$d] * $baiWeight }
    foreach ($d in $shiPred.Keys) { $shiScores[$d] += $shiPred[$d] * $shiWeight }
    foreach ($d in $gePred.Keys) { $geScores[$d] += $gePred[$d] * $geWeight }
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
