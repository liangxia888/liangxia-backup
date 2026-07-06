# 时间窗口动态优化 - 凉夏进化版29.0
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

Write-Output "=== TIME WINDOW DYNAMIC OPTIMIZATION ==="
Write-Output ""

# Define base prediction function
function Get-Prediction($hist, $histTotal, $pos, $weights) {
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

    $transPattern = @{
        0 = @{2=5; 4=2; 7=4; 8=5}
        1 = @{2=7; 1=0; 8=1; 9=2}
        2 = @{7=4; 6=0; 4=3; 3=2}
    }
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans }

    $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }

    $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }

    $posFreq = @{
        0 = @{2=23; 4=20; 6=16; 5=16; 0=14}
        1 = @{1=22; 8=18; 2=16; 6=15; 0=15}
        2 = @{4=20; 2=19; 6=17; 0=16; 7=16}
    }
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq }
    return $scores
}

# Test different time windows
Write-Output "Testing different time windows for weight optimization..."

$windows = @(10, 15, 20, 25, 30, 40, 50)
$bestWindow = 30
$bestAccuracy = 0

foreach ($window in $windows) {
    Write-Output "Testing window=$window..."
    
    $correct = 0
    $totalTests = 0
    $minHistory = 50
    
    for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
        # Use only recent data for weight calculation
        $windowStart = [math]::Max(0, $testIdx - $window)
        $windowData = $data[$windowStart..$testIdx]
        $windowTotal = $windowData.Count
        
        $hist = $data[0..$testIdx]
        $actual = $data[$testIdx + 1]
        $histTotal = $hist.Count
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            # Calculate weights based on recent window performance
            $weights = @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5}
            
            # Simple optimization: try different weight combinations
            $bestPosAccuracy = 0
            $bestPosWeights = $weights
            
            $testWeights = @(
                @{freq=0.2; trans=0.8; hot=0.7; cold=0.1; posfreq=0.5},
                @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5},
                @{freq=0.8; trans=0.2; hot=0.3; cold=0.7; posfreq=0.5},
                @{freq=0.1; trans=0.9; hot=0.9; cold=0.1; posfreq=0.9},
                @{freq=0.9; trans=0.1; hot=0.1; cold=0.9; posfreq=0.1}
            )
            
            foreach ($tw in $testWeights) {
                $wCorrect = 0
                $wTotal = 0
                
                for ($i = [math]::Max(0, $windowTotal-10); $i -lt $windowTotal - 1; $i++) {
                    $wHist = $windowData[0..$i]
                    $wActual = $windowData[$i + 1]
                    $wHistTotal = $wHist.Count
                    
                    $scores = Get-Prediction $wHist $wHistTotal $pos $tw
                    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
                    
                    $wTotal++
                    if ($best.Key -eq $wActual.n[$pos]) {
                        $wCorrect++
                    }
                }
                
                if ($wTotal -gt 0 -and $wCorrect / $wTotal -gt $bestPosAccuracy) {
                    $bestPosAccuracy = $wCorrect / $wTotal
                    $bestPosWeights = $tw
                }
            }
            
            # Use best weights for prediction
            $scores = Get-Prediction $hist $histTotal $pos $bestPosWeights
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $predNum = $best.Key
            
            $totalTests++
            if ($predNum -eq $actual.n[$pos]) {
                $correct++
            }
        }
    }
    
    $accuracy = if ($totalTests -gt 0) { $correct / $totalTests * 100 } else { 0 }
    Write-Output "  Window=$window accuracy: $([math]::Round($accuracy,1))%"
    
    if ($accuracy -gt $bestAccuracy) {
        $bestAccuracy = $accuracy
        $bestWindow = $window
    }
}

Write-Output ""
Write-Output "Best window: $bestWindow with accuracy: $([math]::Round($bestAccuracy,1))%"
Write-Output ""

# Use best window for final prediction
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Time window optimized predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    # Use recent data for weight calculation
    $windowStart = [math]::Max(0, $total - $bestWindow)
    $windowData = $data[$windowStart..($total-1)]
    $windowTotal = $windowData.Count
    
    # Calculate weights based on recent window performance
    $weights = @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5}
    
    # Simple optimization: try different weight combinations
    $bestPosAccuracy = 0
    $bestPosWeights = $weights
    
    $testWeights = @(
        @{freq=0.2; trans=0.8; hot=0.7; cold=0.1; posfreq=0.5},
        @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5},
        @{freq=0.8; trans=0.2; hot=0.3; cold=0.7; posfreq=0.5},
        @{freq=0.1; trans=0.9; hot=0.9; cold=0.1; posfreq=0.9},
        @{freq=0.9; trans=0.1; hot=0.1; cold=0.9; posfreq=0.1}
    )
    
    foreach ($tw in $testWeights) {
        $wCorrect = 0
        $wTotal = 0
        
        for ($i = [math]::Max(0, $windowTotal-10); $i -lt $windowTotal - 1; $i++) {
            $wHist = $windowData[0..$i]
            $wActual = $windowData[$i + 1]
            $wHistTotal = $wHist.Count
            
            $scores = Get-Prediction $wHist $wHistTotal $pos $tw
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            
            $wTotal++
            if ($best.Key -eq $wActual.n[$pos]) {
                $wCorrect++
            }
        }
        
        if ($wTotal -gt 0 -and $wCorrect / $wTotal -gt $bestPosAccuracy) {
            $bestPosAccuracy = $wCorrect / $wTotal
            $bestPosWeights = $tw
        }
    }
    
    $scores = Get-Prediction $data $total $pos $bestPosWeights
    $sorted = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
    Write-Output "  $($posNames[$pos]): $topStr"
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiScores = Get-Prediction $data $total 0 @{freq=0.2; trans=0.8; hot=0.7; cold=0.1; posfreq=0.5}
$shiScores = Get-Prediction $data $total 1 @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}
$geScores = Get-Prediction $data $total 2 @{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63}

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
