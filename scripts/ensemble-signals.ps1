# Ensemble of Multiple Signals - 凉夏进化版33.0
# Combine GA optimized with Markov (properly) and other signals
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

Write-Output "=== ENSEMBLE OF MULTIPLE SIGNALS ==="
Write-Output ""

# Define prediction functions
function Get-GA-Scores($hist, $histTotal, $pos) {
    $weights = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    if ($pos -eq 1) { $weights = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9} }
    if ($pos -eq 2) { $weights = @{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63} }
    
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

    $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans }

    $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }

    $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }

    $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq }
    return $scores
}

function Get-Markov-Scores($hist, $histTotal, $pos) {
    $cur = $hist[$histTotal-1].n[$pos]
    $prev = $hist[$histTotal-2].n[$pos]
    
    # Order-1
    $m1 = @{}
    for ($d=0;$d-le9;$d++){$m1[$d]=0}
    for ($i=0;$i-lt$histTotal-1;$i++){if($hist[$i].n[$pos]-eq$cur){$m1[$hist[$i+1].n[$pos]]++}}
    $s1=0;foreach($v in $m1.Values){$s1+=$v}
    if($s1-gt0){for($d=0;$d-le9;$d++){$m1[$d]/=$s1}}
    
    # Order-2
    $m2=@{}
    for($i=0;$i-lt$histTotal-2;$i++){
        if($hist[$i].n[$pos]-eq$prev -and $hist[$i+1].n[$pos]-eq$cur){
            $to=$hist[$i+2].n[$pos]
            if(-not $m2.ContainsKey($to)){$m2[$to]=0}
            $m2[$to]++
        }
    }
    $s2=0;foreach($v in $m2.Values){$s2+=$v}
    if($s2-gt0){foreach($k in $m2.Keys){$m2[$k]/=$s2}}
    
    # Combine
    $combined = @{}
    for ($d = 0; $d -le 9; $d++) { $combined[$d] = $m1[$d] * 0.6 + $m2[$d] * 0.4 }
    return $combined
}

function Get-Freq-Scores($hist, $histTotal, $pos) {
    $freq = @{}
    for ($d=0;$d-le9;$d++){$freq[$d]=0}
    for ($i=0;$i-lt$histTotal;$i++){$freq[$hist[$i].n[$pos]]++}
    # Normalize
    $s=0;foreach($v in $freq.Values){$s+=$v}
    if($s-gt0){for($d=0;$d-le9;$d++){$freq[$d]/=$s}}
    return $freq
}

function Get-Repeat-Scores($hist, $histTotal, $pos) {
    $scores = @{}
    for ($d=0;$d-le9;$d++){$scores[$d]=0}
    $scores[$hist[$histTotal-1].n[$pos]] = 1
    return $scores
}

function Get-Random-Scores {
    $scores = @{}
    for ($d=0;$d-le9;$d++){$scores[$d]=1.0/10}
    return $scores
}

# Test different ensemble strategies
Write-Output "Testing ensemble strategies..."

$strategies = @(
    @{name="GA Only"; weights=@{ga=1.0; markov=0.0; freq=0.0; repeat=0.0}},
    @{name="GA+Markov"; weights=@{ga=0.7; markov=0.3; freq=0.0; repeat=0.0}},
    @{name="GA+Freq"; weights=@{ga=0.7; markov=0.0; freq=0.3; repeat=0.0}},
    @{name="GA+Repeat"; weights=@{ga=0.7; markov=0.0; freq=0.0; repeat=0.3}},
    @{name="GA+Markov+Freq"; weights=@{ga=0.5; markov=0.3; freq=0.2; repeat=0.0}},
    @{name="GA+Markov+Repeat"; weights=@{ga=0.5; markov=0.3; freq=0.0; repeat=0.2}},
    @{name="GA+All"; weights=@{ga=0.4; markov=0.3; freq=0.2; repeat=0.1}},
    @{name="Markov Only"; weights=@{ga=0.0; markov=1.0; freq=0.0; repeat=0.0}},
    @{name="Freq Only"; weights=@{ga=0.0; markov=0.0; freq=1.0; repeat=0.0}},
    @{name="Repeat Only"; weights=@{ga=0.0; markov=0.0; freq=0.0; repeat=1.0}}
)

$bestStrategy = ""
$bestAccuracy = 0

foreach ($strategy in $strategies) {
    $correct = 0; $t = 0; $minTrain = 50
    
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $ht = $hist.Count
        $actual = $data[$testIdx + 1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $gaScores = Get-GA-Scores $hist $ht $pos
            $markovScores = Get-Markov-Scores $hist $ht $pos
            $freqScores = Get-Freq-Scores $hist $ht $pos
            $repeatScores = Get-Repeat-Scores $hist $ht $pos
            
            $combined = @{}
            for ($d = 0; $d -le 9; $d++) {
                $combined[$d] = $gaScores[$d] * $strategy.weights.ga + 
                                $markovScores[$d] * $strategy.weights.markov + 
                                $freqScores[$d] * $strategy.weights.freq + 
                                $repeatScores[$d] * $strategy.weights.repeat
            }
            
            $best = $combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $t++
            if ($best.Key -eq $actual.n[$pos]) { $correct++ }
        }
    }
    
    $accuracy = if ($t -gt 0) { $correct / $t * 100 } else { 0 }
    Write-Output "  $($strategy.name): $correct / $t = $([math]::Round($accuracy,1))%"
    
    if ($accuracy -gt $bestAccuracy) {
        $bestAccuracy = $accuracy
        $bestStrategy = $strategy.name
    }
}

Write-Output ""
Write-Output "Best strategy: $bestStrategy ($([math]::Round($bestAccuracy,1))%)"
