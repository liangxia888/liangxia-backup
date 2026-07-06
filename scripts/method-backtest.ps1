# FC3D Method Backtest - Find best prediction method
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

Write-Output "=== METHOD BACKTEST ==="
Write-Output "Testing which method best predicts next period"
Write-Output ""

# Method 1: Pure Frequency (top 7 from last 50)
function Get-Freq50($idx) {
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w=[Math]::Max(0,$idx-50)
    for($j=$w;$j-lt $idx;$j++){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
    return ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
}

# Method 2: Multi-window Frequency (50+100 weighted)
function Get-FreqMulti($idx) {
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w50=[Math]::Max(0,$idx-50); $w100=[Math]::Max(0,$idx-100)
    for($j=$w50;$j-lt $idx;$j++){$scores[$data[$j].n[0]]+=2;$scores[$data[$j].n[1]]+=2;$scores[$data[$j].n[2]]+=2}
    for($j=$w100;$j-lt $idx;$j++){$scores[$data[$j].n[0]]+=1;$scores[$data[$j].n[1]]+=1;$scores[$data[$j].n[2]]+=1}
    return ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
}

# Method 3: Position-specific Frequency
function Get-PosFreq($idx) {
    $bai=@{};$shi=@{};$ge=@{}; for($d=0;$d-lt 10;$d++){$bai[$d]=0;$shi[$d]=0;$ge[$d]=0}
    $w=[Math]::Max(0,$idx-50)
    for($j=$w;$j-lt $idx;$j++){$bai[$data[$j].n[0]]++;$shi[$data[$j].n[1]]++;$ge[$data[$j].n[2]]++}
    $topB = ($bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3).Key
    $topS = ($shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3).Key
    $topG = ($ge.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3).Key
    $all = @($topB;$topS;$topG) | Sort-Object -Unique
    return $all
}

# Method 4: SumSpanSim
function Get-SumSpan($idx) {
    $lastSum = $data[$idx-1].n[0]+$data[$idx-1].n[1]+$data[$idx-1].n[2]
    $lastSpan = ($data[$idx-1].n | Measure-Object -Maximum).Maximum - ($data[$idx-1].n | Measure-Object -Minimum).Minimum
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    for($j=[Math]::Max(0,$idx-100);$j-lt $idx;$j++){
        $s=$data[$j].n[0]+$data[$j].n[1]+$data[$j].n[2]
        $sp=($data[$j].n|Measure-Object -Maximum).Maximum-($data[$j].n|Measure-Object -Minimum).Minimum
        $sim=1.0/(1+[Math]::Abs($s-$lastSum)+[Math]::Abs($sp-$lastSpan))
        $scores[$data[$j].n[0]]+=$sim;$scores[$data[$j].n[1]]+=$sim;$scores[$data[$j].n[2]]+=$sim
    }
    return ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
}

# Method 5: Transition Pattern
function Get-Transition($idx) {
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    for($pos=0;$pos-lt 3;$pos++){
        $digit = $data[$idx-1].n[$pos]
        for($j=0;$j-lt $idx-1;$j++){
            if($data[$j].n[$pos] -eq $digit){
                $next = $data[$j+1].n[$pos]
                $dist = $next - $digit
                $target = $digit + $dist
                if($target -ge 0 -and $target -le 9){$scores[$target]++}
            }
        }
    }
    return ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
}

# Method 6: Five Elements
function Get-FiveElements($idx) {
    $element = @{0="Wa";1="Wo";2="Wo";3="Fi";4="Fi";5="Ea";6="Ea";7="Me";8="Me";9="Wa"}
    $gen = @{"Wa"="Wo";"Wo"="Fi";"Fi"="Ea";"Ea"="Me";"Me"="Wa"}
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    for($pos=0;$pos-lt 3;$pos++){
        $el = $element[$data[$idx-1].n[$pos]]
        $nextEl = $gen[$el]
        for($d=0;$d-lt 10;$d++){if($element[$d] -eq $nextEl){$scores[$d]++}}
    }
    return ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
}

# Method 7: Combined (FreqMulti + SumSpan + Transition)
function Get-Combined($idx) {
    $s1 = @{}; for($d=0;$d-lt 10;$d++){$s1[$d]=0}
    $w50=[Math]::Max(0,$idx-50); $w100=[Math]::Max(0,$idx-100)
    for($j=$w50;$j-lt $idx;$j++){$s1[$data[$j].n[0]]+=2;$s1[$data[$j].n[1]]+=2;$s1[$data[$j].n[2]]+=2}
    for($j=$w100;$j-lt $idx;$j++){$s1[$data[$j].n[0]]+=1;$s1[$data[$j].n[1]]+=1;$s1[$data[$j].n[2]]+=1}
    
    $s2 = @{}; for($d=0;$d-lt 10;$d++){$s2[$d]=0}
    $lastSum=$data[$idx-1].n[0]+$data[$idx-1].n[1]+$data[$idx-1].n[2]
    $lastSpan=($data[$idx-1].n|Measure-Object -Maximum).Maximum-($data[$idx-1].n|Measure-Object -Minimum).Minimum
    for($j=[Math]::Max(0,$idx-100);$j-lt $idx;$j++){
        $s=$data[$j].n[0]+$data[$j].n[1]+$data[$j].n[2]
        $sp=($data[$j].n|Measure-Object -Maximum).Maximum-($data[$j].n|Measure-Object -Minimum).Minimum
        $sim=1.0/(1+[Math]::Abs($s-$lastSum)+[Math]::Abs($sp-$lastSpan))
        $s2[$data[$j].n[0]]+=$sim;$s2[$data[$j].n[1]]+=$sim;$s2[$data[$j].n[2]]+=$sim
    }
    
    $combined = @{}; for($d=0;$d-lt 10;$d++){$combined[$d]=$s1[$d]*0.6+$s2[$d]*0.4}
    return ($combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
}

# Run backtest
$methods = @(
    @{name="Freq50"; fn={param($i) Get-Freq50 $i}},
    @{name="FreqMulti"; fn={param($i) Get-FreqMulti $i}},
    @{name="PosFreq"; fn={param($i) Get-PosFreq $i}},
    @{name="SumSpan"; fn={param($i) Get-SumSpan $i}},
    @{name="Transition"; fn={param($i) Get-Transition $i}},
    @{name="FiveElements"; fn={param($i) Get-FiveElements $i}},
    @{name="Combined"; fn={param($i) Get-Combined $i}}
)

$results = @()
foreach ($method in $methods) {
    $hits = 0; $testCount = 0
    for($i=100;$i-lt $total;$i++){
        $set = & $method.fn $i
        $a = $data[$i].n
        $au = $a | Sort-Object -Unique
        if($au.Count -eq 3){
            $ok = $true; foreach($d in $au){if($set -notcontains $d){$ok=$false}}
            if($ok){$hits++}
        }
        $testCount++
    }
    $rate = [math]::Round($hits/$testCount*100,1)
    $results += [pscustomobject]@{name=$method.name; hits=$hits; total=$testCount; rate=$rate}
    Write-Output "$($method.name): $hits / $testCount = $rate%"
}

Write-Output ""
$best = $results | Sort-Object { $_.rate } -Descending | Select-Object -First 1
Write-Output "BEST METHOD: $($best.name) at $($best.rate)%"

Write-Output ""
Write-Output "=== APPLYING BEST METHOD TO PREDICT NEXT ==="
# Apply best method to predict period 152
$bestIdx = $total
$bestSet = switch($best.name){
    "Freq50" { Get-Freq50 $bestIdx }
    "FreqMulti" { Get-FreqMulti $bestIdx }
    "PosFreq" { Get-PosFreq $bestIdx }
    "SumSpan" { Get-SumSpan $bestIdx }
    "Transition" { Get-Transition $bestIdx }
    "FiveElements" { Get-FiveElements $bestIdx }
    "Combined" { Get-Combined $bestIdx }
}
Write-Output "Best 7-code set for next period: $($bestSet -join ', ')"
