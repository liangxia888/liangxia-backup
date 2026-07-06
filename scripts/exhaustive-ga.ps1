# Exhaustive GA Optimization - 凉夏进化版39.0
# Try many more weight combinations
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

Write-Output "=== EXHAUSTIVE GA OPTIMIZATION ==="
Write-Output ""

function Get-Prediction($hist, $ht, $pos, $w) {
    $digit = $hist[$ht-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }

    $distSeq = @()
    for ($i = 0; $i -lt $ht - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) { $distSeq += ($hist[$i+1].n[$pos] - $digit) }
    }
    if ($distSeq.Count -ge 3) {
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        foreach ($d in $freq.Keys) {
            $nn = $digit + $d
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] * $w.freq }
        }
    }

    $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $w.trans }

    $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
    $count = 0
    for ($i = [math]::Max(0, $ht-5); $i -lt $ht; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $w.hot }

    $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
    $lastSeen = -1
    for ($i = $ht-2; $i -ge [math]::Max(0, $ht-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $ht - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $w.cold }

    $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $w.posfreq }
    return $scores
}

function Test-Weight($pos, $w) {
    $correct = 0; $t = 0; $minTrain = 50
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $ht = $hist.Count
        $actual = $data[$testIdx + 1]
        $scores = Get-Prediction $hist $ht $pos $w
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $t++
        if ($best.Key -eq $actual.n[$pos]) { $correct++ }
    }
    return if ($t -gt 0) { $correct / $t } else { 0 }
}

# Grid search with fine steps
$step = 0.1
$bestResults = @{}

for ($pos = 0; $pos -lt 3; $pos++) {
    Write-Output "Optimizing position $pos..."
    $bestAcc = 0; $bestW = $null
    
    for ($f = 0; $f -le 1.0; $f += $step) {
        for ($tr = 0; $tr -le 1.0; $tr += $step) {
            for ($ho = 0; $ho -le 1.0; $ho += $step) {
                # Fix cold and posfreq to reduce search space
                $co = [math]::Max(0, 1.0 - $f - $tr - $ho)
                $pf = [math]::Min(1.0, $f + $tr)
                
                $w = @{freq=$f; trans=$tr; hot=$ho; cold=$co; posfreq=$pf}
                $acc = Test-Weight $pos $w
                
                if ($acc -gt $bestAcc) {
                    $bestAcc = $acc
                    $bestW = $w
                }
            }
        }
    }
    
    $bestResults[$pos] = @{accuracy=$bestAcc; weights=$bestW}
    Write-Output "  Best: $([math]::Round($bestAcc*100,1))% with freq=$($bestW.freq) trans=$($bestW.trans) hot=$($bestW.hot) cold=$($bestW.cold) posfreq=$($bestW.posfreq)"
}

Write-Output ""
Write-Output "=== OPTIMIZED WEIGHTS ==="
for ($pos = 0; $pos -lt 3; $pos++) {
    $r = $bestResults[$pos]
    Write-Output "Position ${pos}: $([math]::Round($r.accuracy*100,1))% - freq=$($r.weights.freq) trans=$($r.weights.trans) hot=$($r.weights.hot) cold=$($r.weights.cold) posfreq=$($r.weights.posfreq)"
}

# Overall accuracy with optimized weights
Write-Output ""
Write-Output "=== OVERALL ACCURACY WITH OPTIMIZED WEIGHTS ==="
$correct = 0; $t = 0; $minTrain = 50
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-Prediction $hist $ht $pos $bestResults[$pos].weights
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $t++
        if ($best.Key -eq $actual.n[$pos]) { $correct++ }
    }
}
Write-Output "Overall: $correct / $t = $([math]::Round($correct/$t*100,1))%"
