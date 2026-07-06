# Rolling Window GA Optimization - 凉夏进化版32.0
# The key insight: optimize weights using proper rolling window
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

Write-Output "=== ROLLING WINDOW GA OPTIMIZATION ==="
Write-Output ""

# Define the prediction function
function Get-Prediction($hist, $histTotal, $pos, $weights) {
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }

    # Feature 1: Distance frequency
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

    # Feature 2: Transition pattern
    $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans }

    # Feature 3: Hot number transition
    $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }

    # Feature 4: Cold number transition
    $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }

    # Feature 5: Position frequency
    $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq }

    # Feature 6: Recent pattern (last 3 periods)
    if ($histTotal -ge 4) {
        $recent = @($hist[$histTotal-2].n[$pos], $hist[$histTotal-3].n[$pos], $hist[$histTotal-4].n[$pos])
        $avg = ($recent[0] + $recent[1] + $recent[2]) / 3
        # Weight towards average
        for ($d = 0; $d -le 9; $d++) {
            $dist = [math]::Abs($d - $avg)
            $scores[$d] += (1 / (1 + $dist)) * $weights.recent
        }
    }

    # Feature 7: Odd/even pattern
    $oddCount = 0
    for ($i = [math]::Max(0, $histTotal-3); $i -lt $histTotal; $i++) {
        if ($hist[$i].n[$pos] % 2 -ne 0) { $oddCount++ }
    }
    $nextOddBias = if ($oddCount -ge 2) { 0 } else { 1 }  # If mostly odd, predict even
    for ($d = 0; $d -le 9; $d++) {
        if (($d % 2 -eq 0) -eq ($nextOddBias -eq 0)) {
            $scores[$d] += $weights.oddEven
        }
    }

    # Feature 8: Big/small pattern
    $bigCount = 0
    for ($i = [math]::Max(0, $histTotal-3); $i -lt $histTotal; $i++) {
        if ($hist[$i].n[$pos] -ge 5) { $bigCount++ }
    }
    $nextBigBias = if ($bigCount -ge 2) { 0 } else { 1 }
    for ($d = 0; $d -le 9; $d++) {
        if (($d -ge 5) -eq ($nextBigBias -eq 1)) {
            $scores[$d] += $weights.bigSmall
        }
    }

    return $scores
}

# Rolling window optimization: optimize weights on training data, test on next period
Write-Output "Rolling window GA optimization..."

# Define weight ranges to search
$weightSteps = @(0.0, 0.2, 0.4, 0.6, 0.8, 1.0)
$minTrain = 50
$correct = 0
$totalTests = 0

for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    # Optimize weights on the last 30 periods before testIdx
    $optStart = [math]::Max(0, $testIdx - 30)
    $optEnd = $testIdx
    
    $bestWeights = @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5; recent=0.5; oddEven=0.5; bigSmall=0.5}
    $bestAccuracy = 0
    
    # Grid search over weight combinations (simplified)
    $testWeights = @(
        @{freq=0.2; trans=0.8; hot=0.7; cold=0.1; posfreq=0.5; recent=0.3; oddEven=0.2; bigSmall=0.2},
        @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5; recent=0.5; oddEven=0.5; bigSmall=0.5},
        @{freq=0.8; trans=0.2; hot=0.3; cold=0.7; posfreq=0.5; recent=0.7; oddEven=0.8; bigSmall=0.8},
        @{freq=0.1; trans=0.9; hot=0.9; cold=0.1; posfreq=0.9; recent=0.1; oddEven=0.1; bigSmall=0.1},
        @{freq=0.9; trans=0.1; hot=0.1; cold=0.9; posfreq=0.1; recent=0.9; oddEven=0.9; bigSmall=0.9},
        @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55; recent=0.3; oddEven=0.2; bigSmall=0.2},
        @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9; recent=0.5; oddEven=0.5; bigSmall=0.5},
        @{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63; recent=0.4; oddEven=0.3; bigSmall=0.3}
    )
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        foreach ($tw in $testWeights) {
            $wCorrect = 0; $wTotal = 0
            for ($i = $optStart; $i -lt $optEnd; $i++) {
                $hist = $data[0..$i]
                $ht = $hist.Count
                $actual = $data[$i + 1]
                $scores = Get-Prediction $hist $ht $pos $tw
                $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
                $wTotal++
                if ($best.Key -eq $actual.n[$pos]) { $wCorrect++ }
            }
            if ($wTotal -gt 0 -and $wCorrect / $wTotal -gt $bestAccuracy) {
                $bestAccuracy = $wCorrect / $wTotal
                $bestWeights = $tw
            }
        }
        
        # Predict with best weights
        $hist = $data[0..$testIdx]
        $ht = $hist.Count
        $actual = $data[$testIdx + 1]
        $scores = Get-Prediction $hist $ht $pos $bestWeights
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        
        $totalTests++
        if ($best.Key -eq $actual.n[$pos]) { $correct++ }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Rolling window GA optimization: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
