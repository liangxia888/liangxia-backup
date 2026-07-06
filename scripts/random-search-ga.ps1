# Random Search GA - Fast Optimization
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

Write-Output "=== RANDOM SEARCH GA OPTIMIZATION ==="
Write-Output ""

function Get-Score($hist, $ht, $pos, $w) {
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

function Test-Weights($pos, $w) {
    $correct = 0; $t = 0
    for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $ht = $hist.Count
        $actual = $data[$testIdx + 1]
        $scores = Get-Score $hist $ht $pos $w
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $t++
        if ($best.Key -eq $actual.n[$pos]) { $correct++ }
    }
    return if ($t -gt 0) { $correct / $t } else { 0 }
}

# Random search: 1000 random weight combinations per position
$iterations = 1000
$bestResults = @{}

for ($pos = 0; $pos -lt 3; $pos++) {
    Write-Output "Position $pos : Searching $iterations random combinations..."
    $bestAcc = 0; $bestW = $null
    
    for ($iter = 0; $iter -lt $iterations; $iter++) {
        $w = @{
            freq = [math]::Round((Get-Random -Minimum 0 -Maximum 1000) / 1000, 3)
            trans = [math]::Round((Get-Random -Minimum 0 -Maximum 1000) / 1000, 3)
            hot = [math]::Round((Get-Random -Minimum 0 -Maximum 1000) / 1000, 3)
            cold = [math]::Round((Get-Random -Minimum 0 -Maximum 1000) / 1000, 3)
            posfreq = [math]::Round((Get-Random -Minimum 0 -Maximum 1000) / 1000, 3)
        }
        $acc = Test-Weights $pos $w
        if ($acc -gt $bestAcc) {
            $bestAcc = $acc
            $bestW = $w
            Write-Output "  New best: $([math]::Round($bestAcc*100,1))% f=$($w.freq) t=$($w.trans) h=$($w.hot) c=$($w.cold) pf=$($w.posfreq)"
        }
    }
    $bestResults[$pos] = @{accuracy=$bestAcc; weights=$bestW}
    Write-Output "  Final best: $([math]::Round($bestAcc*100,1))%"
    Write-Output ""
}

Write-Output "=== FINAL OPTIMIZED WEIGHTS ==="
for ($pos = 0; $pos -lt 3; $pos++) {
    $r = $bestResults[$pos]
    Write-Output "Pos ${pos}: $([math]::Round($r.accuracy*100,1))% f=$($r.weights.freq) t=$($r.weights.trans) h=$($r.weights.hot) c=$($r.weights.cold) pf=$($r.weights.posfreq)"
}

# Overall
$correct = 0; $t = 0
for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-Score $hist $ht $pos $bestResults[$pos].weights
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $t++
        if ($best.Key -eq $actual.n[$pos]) { $correct++ }
    }
}
Write-Output ""
Write-Output "Overall optimized: $correct / $t = $([math]::Round($correct/$t*100,1))%"

# Compare with previous best
Write-Output ""
Write-Output "=== COMPARISON ==="
$prevCorrect = 0; $prevT = 0
$prevW = @{0=@{freq=0.2;trans=0.78;hot=0.7;cold=0.15;posfreq=0.55}; 1=@{freq=0.77;trans=0.94;hot=0.32;cold=0.69;posfreq=0.9}; 2=@{freq=0.05;trans=0.3;hot=0.54;cold=0.19;posfreq=0.63}}
for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-Score $hist $ht $pos $prevW[$pos]
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $prevT++
        if ($best.Key -eq $actual.n[$pos]) { $prevCorrect++ }
    }
}
Write-Output "Previous best: $prevCorrect / $prevT = $([math]::Round($prevCorrect/$prevT*100,1))%"
