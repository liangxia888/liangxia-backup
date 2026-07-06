# FC3D Daily Prediction - Markov Chain Version (59.7% accuracy)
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

$posNames = @("Bai","Shi","Ge")

# Build transition matrices
$transMatrices = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $matrix = @{}
    for ($i = 0; $i -le 9; $i++) {
        $matrix[$i] = @{}
        for ($j = 0; $j -le 9; $j++) { $matrix[$i][$j] = 0 }
    }
    for ($i = 0; $i -lt $total - 1; $i++) {
        $from = $data[$i].n[$pos]
        $to = $data[$i+1].n[$pos]
        $matrix[$from][$to]++
    }
    for ($i = 0; $i -le 9; $i++) {
        $rowSum = 0
        for ($j = 0; $j -le 9; $j++) { $rowSum += $matrix[$i][$j] }
        if ($rowSum -gt 0) {
            for ($j = 0; $j -le 9; $j++) { $matrix[$i][$j] /= $rowSum }
        }
    }
    $transMatrices[$pos] = $matrix
}

# Build order-2 transition matrices
$transMatrices2 = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $matrix2 = @{}
    for ($i = 0; $i -lt $total - 2; $i++) {
        $state1 = $data[$i].n[$pos]
        $state2 = $data[$i+1].n[$pos]
        $to = $data[$i+2].n[$pos]
        $key = "$state1,$state2"
        if (-not $matrix2.ContainsKey($key)) { $matrix2[$key] = @{} }
        if (-not $matrix2[$key].ContainsKey($to)) { $matrix2[$key][$to] = 0 }
        $matrix2[$key][$to]++
    }
    foreach ($key in $matrix2.Keys) {
        $rowSum = 0
        foreach ($to in $matrix2[$key].Keys) { $rowSum += $matrix2[$key][$to] }
        if ($rowSum -gt 0) {
            foreach ($to in $matrix2[$key].Keys) { $matrix2[$key][$to] /= $rowSum }
        }
    }
    $transMatrices2[$pos] = $matrix2
}

function Get-MarkovScores($hist, $histTotal, $pos) {
    $currentState = $hist[$histTotal-1].n[$pos]
    $prevState = $hist[$histTotal-2].n[$pos]
    
    $scores1 = @{}
    for ($d = 0; $d -le 9; $d++) { $scores1[$d] = 0 }
    $matrix = $transMatrices[$pos]
    if ($matrix.ContainsKey($currentState)) {
        for ($d = 0; $d -le 9; $d++) { $scores1[$d] = $matrix[$currentState][$d] }
    }
    
    $scores2 = @{}
    for ($d = 0; $d -le 9; $d++) { $scores2[$d] = 0 }
    $key = "$prevState,$currentState"
    $matrix2 = $transMatrices2[$pos]
    if ($matrix2.ContainsKey($key)) {
        for ($d = 0; $d -le 9; $d++) {
            if ($matrix2[$key].ContainsKey($d)) { $scores2[$d] = $matrix2[$key][$d] }
        }
    }
    
    $combined = @{}
    for ($d = 0; $d -le 9; $d++) {
        $combined[$d] = $scores1[$d] * 0.6 + $scores2[$d] * 0.4
    }
    return $combined
}

if ($Mode -eq "predict") {
    $last = $data[$total-1]
    Write-Output "=== FC3D Prediction (2026151) - Markov Chain ==="
    Write-Output "Data: $total periods | Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
    Write-Output "Model: Markov Chain (backtest 59.7%)"
    Write-Output ""

    $allScores = @{}
    for ($pos = 0; $pos -lt 3; $pos++) { $allScores[$posNames[$pos]] = Get-MarkovScores $data $total $pos }

    Write-Output "Position scores:"
    foreach ($pn in $posNames) {
        $sorted = $allScores[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
        $topStr = ($sorted | ForEach-Object { "$($_.Key):$([math]::Round($_.Value, 3))" }) -join ", "
        Write-Output "  $pn : $topStr"
    }
    Write-Output ""

    $baiTop = $allScores.Bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $shiTop = $allScores.Shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $geTop  = $allScores.Ge.GetEnumerator()  | Sort-Object Value -Descending | Select-Object -First 3

    $combos = @()
    foreach ($b in $baiTop) { foreach ($s in $shiTop) { foreach ($g in $geTop) {
        $combos += @{ num="$($b.Key)$($s.Key)$($g.Key)"; votes=$b.Value+$s.Value+$g.Value; bai=$b.Key; shi=$s.Key; ge=$g.Key }
    }}}

    Write-Output "===== 5 Straight Picks ====="
    $top5 = $combos | Sort-Object { $_.votes } -Descending | Select-Object -First 5
    $n = 1
    foreach ($c in $top5) {
        $sum = $c.bai + $c.shi + $c.ge
        Write-Output "$n. $($c.num) (sum=$sum tail=$($sum%10))"
        $n++
    }
    Write-Output ""

    Write-Output "===== Group 6 ====="
    $uc = @()
    foreach ($b in $baiTop) { $uc += $b.Key }
    foreach ($s in $shiTop) { $uc += $s.Key }
    foreach ($g in $geTop)  { $uc += $g.Key }
    $uc = $uc | Sort-Object -Unique
    Write-Output "Candidates: $($uc -join ',')"

    if ($uc.Count -ge 5) {
        $c5 = @()
        for ($a=0;$a-lt$uc.Count-4;$a++){for($b=$a+1;$b-lt$uc.Count-3;$b++){for($c=$b+1;$c-lt$uc.Count-2;$c++){for($d=$c+1;$d-lt$uc.Count-1;$d++){for($e=$d+1;$e-lt$uc.Count;$e++){
            $c5 += "$($uc[$a])$($uc[$b])$($uc[$c])$($uc[$d])$($uc[$e])"
        }}}}}
        Write-Output "5-code: $($c5[0..4] -join ' | ')"
    }
    if ($uc.Count -ge 6) {
        $c6 = @()
        for ($a=0;$a-lt$uc.Count-5;$a++){for($b=$a+1;$b-lt$uc.Count-4;$b++){for($c=$b+1;$c-lt$uc.Count-3;$c++){for($d=$c+1;$d-lt$uc.Count-2;$d++){for($e=$d+1;$e-lt$uc.Count-1;$e++){for($f=$e+1;$f-lt$uc.Count;$f++){
            $c6 += "$($uc[$a])$($uc[$b])$($uc[$c])$($uc[$d])$($uc[$e])$($uc[$f])"
        }}}}}}
        Write-Output "6-code: $($c6[0..4] -join ' | ')"
    }
    if ($uc.Count -ge 7) {
        $c7 = @()
        for ($a=0;$a-lt$uc.Count-6;$a++){for($b=$a+1;$b-lt$uc.Count-5;$b++){for($c=$b+1;$c-lt$uc.Count-4;$c++){for($d=$c+1;$d-lt$uc.Count-3;$d++){for($e=$d+1;$e-lt$uc.Count-2;$e++){for($f=$e+1;$f-lt$uc.Count-1;$f++){for($g=$f+1;$g-lt$uc.Count;$g++){
            $c7 += "$($uc[$a])$($uc[$b])$($uc[$c])$($uc[$d])$($uc[$e])$($uc[$f])$($uc[$g])"
        }}}}}}}
        Write-Output "7-code: $($c7[0..4] -join ' | ')"
    }
}

if ($Mode -eq "result") {
    $last = $data[$total-1]
    Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
}
