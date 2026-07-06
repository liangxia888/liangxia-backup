# FC3D 5-Pick Generator - All Signals Combined
param([string]$Mode = "predict")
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

# GA weights
$posWeights = @{
    Bai = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    Shi = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}
    Ge  = @{freq=0.05; trans=0.3;  hot=0.54; cold=0.19; posfreq=0.63}
}
$transPattern = @{
    Bai = @{2=5; 4=2; 7=4; 8=5}
    Shi = @{2=7; 1=0; 8=1; 9=2}
    Ge  = @{7=4; 6=0; 4=3; 3=2}
}
$hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
$coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
$posFreq = @{
    Bai = @{2=23; 4=20; 6=16; 5=16; 0=14}
    Shi = @{1=22; 8=18; 2=16; 6=15; 0=15}
    Ge  = @{4=20; 2=19; 6=17; 0=16; 7=16}
}
$posNames = @("Bai","Shi","Ge")

function Get-GAScores($hist, $histTotal, $pos) {
    $pn = $posNames[$pos]
    $weights = $posWeights[$pn]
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
    if ($transPattern[$pn].ContainsKey($digit)) { $scores[$transPattern[$pn][$digit]] += 5 * $weights.trans }
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }
    foreach ($d in $posFreq[$pn].Keys) { $scores[$d] += $posFreq[$pn][$d] / 10 * $weights.posfreq }
    return $scores
}

function Get-NarrowDist($hist, $histTotal, $pos) {
    # Narrow distance pattern: when digit X appears, next same-position digit distance
    $digit = $hist[$histTotal-1].n[$pos]
    $dists = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) {
            $dists += ($hist[$i+1].n[$pos] - $digit)
        }
    }
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    if ($dists.Count -ge 2) {
        # Predict next distance based on trend
        $lastDist = $dists[$dists.Count-1]
        $prevDist = $dists[$dists.Count-2]
        $diff = $lastDist - $prevDist
        $predictedDist = $lastDist + $diff
        $predicted = $digit + $predictedDist
        if ($predicted -ge 0 -and $predicted -le 9) { $scores[$predicted] += 3 }
        # Also give score to distance pattern frequency
        $dfreq = @{}
        foreach ($dd in $dists) { if (-not $dfreq.ContainsKey($dd)) { $dfreq[$dd] = 0 }; $dfreq[$dd]++ }
        foreach ($dd in $dfreq.Keys) {
            $nn = $digit + $dd
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $dfreq[$dd] * 0.5 }
        }
    }
    return $scores
}

function Get-MetaScores($hist, $histTotal, $pos) {
    # Metaphysics: five elements, yin-yang, Luo Shu
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    # Five elements cycle: Wood(1,2)->Fire(3,4)->Earth(5,6)->Metal(7,8)->Water(9,0)
    $element = @{0="Water";1="Wood";2="Wood";3="Fire";4="Fire";5="Earth";6="Earth";7="Metal";8="Metal";9="Water"}
    $generate = @{"Water"="Wood";"Wood"="Fire";"Fire"="Earth";"Earth"="Metal";"Metal"="Water"}
    $currentEl = $element[$digit]
    $nextEl = $generate[$currentEl]
    for ($d = 0; $d -le 9; $d++) {
        if ($element[$d] -eq $nextEl) { $scores[$d] += 1.5 }
    }
    
    # Yin-Yang balance: even=yin, odd=yang
    $recent = @()
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { $recent += $hist[$i].n[$pos] }
    $yinCount = ($recent | Where-Object { $_ % 2 -eq 0 }).Count
    $yangCount = 5 - $yinCount
    if ($yinCount -ge 4) { for ($d=1;$d-lt 10;$d+=2){$scores[$d]+=1} }
    if ($yangCount -ge 4) { for ($d=0;$d-lt 10;$d+=2){$scores[$d]+=1} }
    
    # Luo Shu: pair relationships (1-6, 2-7, 3-8, 4-9, 5-0)
    $luoPairs = @{1=6;6=1;2=7;7=2;3=8;8=3;4=9;9=4;5=0;0=5}
    if ($luoPairs.ContainsKey($digit)) { $scores[$luoPairs[$digit]] += 1 }
    
    return $scores
}

function Get-FreqScores($hist, $histTotal, $pos, $window) {
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    $start = [Math]::Max(0, $histTotal - $window)
    for ($i = $start; $i -lt $histTotal; $i++) {
        $scores[$hist[$i].n[$pos]]++
    }
    return $scores
}

if ($Mode -eq "predict") {
    $last = $data[$total-1]
    $nextPeriod = [int]$last.period + 1
    Write-Output "=== FC3D Prediction ($nextPeriod) - 5 Picks ==="
    Write-Output "Data: $total periods | Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
    Write-Output ""

    # Combine all signals per position
    $finalScores = @{}
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $ga = Get-GAScores $data $total $pos
        $nd = Get-NarrowDist $data $total $pos
        $meta = Get-MetaScores $data $total $pos
        $f50 = Get-FreqScores $data $total $pos 50
        $f100 = Get-FreqScores $data $total $pos 100
        
        $combined = @{}
        for ($d = 0; $d -le 9; $d++) {
            $combined[$d] = $ga[$d] * 0.4 + $nd[$d] * 0.15 + $meta[$d] * 0.1 + $f50[$d] * 0.2 + $f100[$d] * 0.15
        }
        $finalScores[$pn] = $combined
    }

    Write-Output "Position scores (all signals):"
    foreach ($pn in $posNames) {
        $sorted = $finalScores[$pn].GetEnumerator() | Sort-Object Value -Descending
        $topStr = ($sorted | Select-Object -First 5 | ForEach-Object { "$($_.Key):$([math]::Round($_.Value,2))" }) -join ", "
        Write-Output "  $pn : $topStr"
    }
    Write-Output ""

    # Generate all 1000 combos with scores
    $allCombos = @()
    for ($b = 0; $b -lt 10; $b++) {
        for ($s = 0; $s -lt 10; $s++) {
            for ($g = 0; $g -lt 10; $g++) {
                $score = $finalScores.Bai[$b] + $finalScores.Shi[$s] + $finalScores.Ge[$g]
                $sum = $b + $s + $g
                $span = (@($b,$s,$g) | Measure-Object -Maximum).Maximum - (@($b,$s,$g) | Measure-Object -Minimum).Minimum
                $oddCount = (@($b,$s,$g) | Where-Object { $_ % 2 -eq 1 }).Count
                $bigCount = (@($b,$s,$g) | Where-Object { $_ -ge 5 }).Count
                $uniqueCount = (@($b,$s,$g) | Sort-Object -Unique).Count
                $type = if ($uniqueCount -eq 1) { "BaoZi" } elseif ($uniqueCount -eq 2) { "Zu3" } else { "Zu6" }
                
                $allCombos += @{
                    num = "$b$s$g"
                    score = $score
                    sum = $sum
                    span = $span
                    odd = $oddCount
                    big = $bigCount
                    type = $type
                    bai = $b
                    shi = $s
                    ge = $g
                }
            }
        }
    }

    # Sort by score and take top 5
    $top5 = $allCombos | Sort-Object { $_.score } -Descending | Select-Object -First 5

    Write-Output "===== 5 STRAIGHT PICKS ====="
    Write-Output ""

    # Group by type
    $zu6 = $top5 | Where-Object { $_.type -eq "Zu6" }
    $zu3 = $top5 | Where-Object { $_.type -eq "Zu3" }
    $baozi = $top5 | Where-Object { $_.type -eq "BaoZi" }

    Write-Output "Type distribution: Zu6=$($zu6.Count) Zu3=$($zu3.Count) BaoZi=$($baozi.Count)"
    Write-Output ""

    # Display
    $n = 1
    foreach ($c in $top5) {
        $line = "$n.$($c.num) (s=$($c.sum) sp=$($c.span) $($c.type))"
        Write-Output $line
        $n++
    }

    Write-Output ""
    Write-Output "===== GROUP 6 RECOMMENDATIONS ====="
    # Use multi-window frequency for Group 6
    $g6Freq = @{}; for($d=0;$d-lt 10;$d++){$g6Freq[$d]=0}
    # Multi-window: 50+100+150
    $w50 = [Math]::Max(0, $total-50)
    $w100 = [Math]::Max(0, $total-100)
    for ($i=$w50;$i-lt $total;$i++){$g6Freq[$data[$i].n[0]]+=2;$g6Freq[$data[$i].n[1]]+=2;$g6Freq[$data[$i].n[2]]+=2}
    for ($i=$w100;$i-lt $total;$i++){$g6Freq[$data[$i].n[0]]+=1;$g6Freq[$data[$i].n[1]]+=1;$g6Freq[$data[$i].n[2]]+=1}
    # Add SumSpanSim
    $lastSum = $last.n[0]+$last.n[1]+$last.n[2]
    $lastSpan = ($last.n | Measure-Object -Maximum).Maximum - ($last.n | Measure-Object -Minimum).Minimum
    for ($i=1;$i-lt $total;$i++){
        $s=$data[$i].n[0]+$data[$i].n[1]+$data[$i].n[2]
        $sp=($data[$i].n|Measure-Object -Maximum).Maximum-($data[$i].n|Measure-Object -Minimum).Minimum
        $sim=1.0/(1+[Math]::Abs($s-$lastSum)+[Math]::Abs($sp-$lastSpan))
        $g6Freq[$data[$i].n[0]]+=$sim*3;$g6Freq[$data[$i].n[1]]+=$sim*3;$g6Freq[$data[$i].n[2]]+=$sim*3
    }
    $g6Ranked = $g6Freq.GetEnumerator() | Sort-Object Value -Descending

    Write-Output "Multi-signal ranking:"
    Write-Output "  $(($g6Ranked | ForEach-Object { "$($_.Key):$([math]::Round($_.Value,1))" }) -join ', ')"

    $g6Top5 = ($g6Ranked | Select-Object -First 5).Key | Sort-Object
    $g6Top6 = ($g6Ranked | Select-Object -First 6).Key | Sort-Object
    $g6Top7 = ($g6Ranked | Select-Object -First 7).Key | Sort-Object
    $g6Top8 = ($g6Ranked | Select-Object -First 8).Key | Sort-Object

    Write-Output ""
    Write-Output "  5-code: $($g6Top5 -join '')"
    Write-Output "  6-code: $($g6Top6 -join '')"
    Write-Output "  7-code: $($g6Top7 -join '')"
    Write-Output "  8-code: $($g6Top8 -join '') (recommended for safety)"

    Write-Output ""
    Write-Output "===== GROUP 3 RECOMMENDATIONS ====="
    # Zu3: pick pair digit + 2-3 single digits
    $topFreq = ($g6Ranked | Select-Object -First 4).Key
    Write-Output "  Pair candidates: $($topFreq[0]),$($topFreq[1]) (top2 frequent)"
    Write-Output "  Zu3 4-code: $($topFreq -join '') (pair from top2 + singles from rest)"

    Write-Output ""
    Write-Output "Model: GA+NarrowDist+Meta+MultiFreq+SumSpanSim (all signals)"
}

if ($Mode -eq "result") {
    $last = $data[$total-1]
    Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
}
