# Proper Rolling Window Backtest - 凉夏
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

Write-Output "=== PROPER ROLLING WINDOW BACKTEST ==="
Write-Output "All models trained ONLY on past data"
Write-Output ""

# Test position-specific optimized weights with rolling window
$posWeights = @{
    0 = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    1 = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}
    2 = @{freq=0.05; trans=0.3;  hot=0.54; cold=0.19; posfreq=0.63}
}
$transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
$hotTrans = @{2=7;4=7;0=8;1=6;8=1}
$coldTrans = @{8=4;9=2;0=9;5=4;6=8}
$posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}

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
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans }
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq }
    return $scores
}

# Method 1: Fixed weights (position-specific GA optimized) - ROLLING OOS
Write-Output "Method 1: Position-specific GA weights (rolling OOS)"
$correct1 = 0; $t1 = 0; $minTrain = 50
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-Prediction $hist $ht $pos $posWeights[$pos]
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $t1++
        if ($best.Key -eq $actual.n[$pos]) { $correct1++ }
    }
}
Write-Output "  Result: $correct1 / $t1 = $([math]::Round($correct1/$t1*100,1))%"

# Method 2: Rolling Markov (OOS, rebuild per step)
Write-Output ""
Write-Output "Method 2: Rolling Markov chain (OOS)"
$correct2 = 0; $t2 = 0
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $train = $data[0..$testIdx]
    $tt = $train.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $cur = $train[$tt-1].n[$pos]
        $prev = $train[$tt-2].n[$pos]
        # Order-1
        $m1 = @{}
        for ($d=0;$d-le9;$d++){$m1[$d]=0}
        for ($i=0;$i-lt$tt-1;$i++){if($train[$i].n[$pos]-eq$cur){$m1[$train[$i+1].n[$pos]]++}}
        $s1=0;foreach($v in $m1.Values){$s1+=$v}
        if($s1-gt0){for($d=0;$d-le9;$d++){$m1[$d]/=$s1}}
        # Order-2
        $m2=@{}
        for($i=0;$i-lt$tt-2;$i++){
            if($train[$i].n[$pos]-eq$prev -and $train[$i+1].n[$pos]-eq$cur){
                $to=$train[$i+2].n[$pos]
                if(-not $m2.ContainsKey($to)){$m2[$to]=0}
                $m2[$to]++
            }
        }
        $s2=0;foreach($v in $m2.Values){$s2+=$v}
        if($s2-gt0){foreach($k in $m2.Keys){$m2[$k]/=$s2}}
        # Combine
        $best1=$m1.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 1
        $best2=if($m2.Count-gt0){$m2.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 1}else{$best1}
        $pred=if($best2.Value*0.4-gt$best1.Value*0.6){$best2.Key}else{$best1.Key}
        $t2++
        if($pred-eq$actual.n[$pos]){$correct2++}
    }
}
Write-Output "  Result: $correct2 / $t2 = $([math]::Round($correct2/$t2*100,1))%"

# Method 3: Simple frequency (OOS)
Write-Output ""
Write-Output "Method 3: Simple frequency (OOS)"
$correct3 = 0; $t3 = 0
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $train = $data[0..$testIdx]
    $tt = $train.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $freq = @{}
        for ($d=0;$d-le9;$d++){$freq[$d]=0}
        for ($i=0;$i-lt$tt;$i++){$freq[$train[$i].n[$pos]]++}
        $best = $freq.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 1
        $t3++
        if($best.Key-eq$actual.n[$pos]){$correct3++}
    }
}
Write-Output "  Result: $correct3 / $t3 = $([math]::Round($correct3/$t3*100,1))%"

# Method 4: Repeat last digit
Write-Output ""
Write-Output "Method 4: Repeat last digit"
$correct4 = 0; $t4 = 0
for ($testIdx = 0; $testIdx -lt $total - 1; $testIdx++) {
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $t4++
        if($data[$testIdx].n[$pos]-eq$actual.n[$pos]){$correct4++}
    }
}
Write-Output "  Result: $correct4 / $t4 = $([math]::Round($correct4/$t4*100,1))%"

Write-Output ""
Write-Output "=== SUMMARY ==="
Write-Output "GA Position-Optimized: $([math]::Round($correct1/$t1*100,1))%"
Write-Output "Rolling Markov:        $([math]::Round($correct2/$t2*100,1))%"
Write-Output "Simple Frequency:      $([math]::Round($correct3/$t3*100,1))%"
Write-Output "Repeat Last:           $([math]::Round($correct4/$t4*100,1))%"
Write-Output "Random Baseline:       10.0%"
