# FC3D Advanced Research - Round 2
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

$results = @()

# Method: Adaptive window (use shorter window when volatile, longer when stable)
Write-Output "=== ADAPTIVE WINDOW ==="
$hits=0;$testCount=0
for($i=50;$i-lt $total;$i++){
    # Measure volatility: count unique digits in last 10 periods
    $recentUnique = @()
    for($j=$i-10;$j-lt $i;$j++){$recentUnique += $data[$j].n[0];$recentUnique += $data[$j].n[1];$recentUnique += $data[$j].n[2]}
    $uCount = ($recentUnique | Sort-Object -Unique).Count
    $win = if($uCount -ge 8){30}elseif($uCount -ge 6){50}else{70}
    
    $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w=[Math]::Max(0,$i-$win)
    for($j=$w;$j-lt $i;$j++){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
    $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
    $a=$data[$i].n;$au=$a|Sort-Object -Unique
    if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
    $testCount++
}
$rate=[math]::Round($hits/$testCount*100,1)
$results+=[pscustomobject]@{method="Adaptive";rate=$rate}
Write-Output "  Adaptive: $rate%"

# Method: Frequency + Recency hybrid (score = freq * recency_bonus)
Write-Output ""
Write-Output "=== FREQ+RECENCY HYBRID ==="
$hits=0;$testCount=0
for($i=50;$i-lt $total;$i++){
    $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){
        $age = $i - $j
        $recencyBonus = if($age -le 5){2}elseif($age -le 10){1.5}else{1}
        $scores[$data[$j].n[0]]+=$recencyBonus;$scores[$data[$j].n[1]]+=$recencyBonus;$scores[$data[$j].n[2]]+=$recencyBonus
    }
    $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
    $a=$data[$i].n;$au=$a|Sort-Object -Unique
    if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
    $testCount++
}
$rate=[math]::Round($hits/$testCount*100,1)
$results+=[pscustomobject]@{method="FreqRecency";rate=$rate}
Write-Output "  FreqRecency: $rate%"

# Method: Gap-based (prefer digits that are "due")
Write-Output ""
Write-Output "=== GAP-BASED (DUE DIGITS) ==="
$hits=0;$testCount=0
for($i=50;$i-lt $total;$i++){
    $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    for($d=0;$d-lt 10;$d++){
        # Find last appearance of digit $d
        $lastSeen = -1
        for($j=$i-1; $j -ge [Math]::Max(0,$i-50); $j--){
            if($data[$j].n[0] -eq $d -or $data[$j].n[1] -eq $d -or $data[$j].n[2] -eq $d){
                $lastSeen = $i - $j; break
            }
        }
        if($lastSeen -gt 0){
            # Score = gap * frequency_weight
            $freq=0
            for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){
                if($data[$j].n[0] -eq $d){$freq++}
                if($data[$j].n[1] -eq $d){$freq++}
                if($data[$j].n[2] -eq $d){$freq++}
            }
            $scores[$d] = $lastSeen * 0.3 + $freq * 0.7
        }
    }
    $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
    $a=$data[$i].n;$au=$a|Sort-Object -Unique
    if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
    $testCount++
}
$rate=[math]::Round($hits/$testCount*100,1)
$results+=[pscustomobject]@{method="GapBased";rate=$rate}
Write-Output "  GapBased: $rate%"

# Method: Pair frequency (digit pairs that appear together)
Write-Output ""
Write-Output "=== PAIR FREQUENCY ==="
$hits=0;$testCount=0
for($i=50;$i-lt $total;$i++){
    $pairScores=@{};for($d=0;$d-lt 10;$d++){$pairScores[$d]=0}
    # Count digit co-occurrence with last period's digits
    $lastDigits = @($data[$i-1].n[0],$data[$i-1].n[1],$data[$i-1].n[2]) | Sort-Object -Unique
    for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){
        $jd = @($data[$j].n[0],$data[$j].n[1],$data[$j].n[2]) | Sort-Object -Unique
        # If this period shares digits with last period, boost those digits' co-occurring digits
        $shared = 0
        foreach($ld in $lastDigits){if($jd -contains $ld){$shared++}}
        if($shared -ge 1){
            foreach($d in $jd){$pairScores[$d]+=$shared}
        }
    }
    # Also add base frequency
    $freq=@{};for($d=0;$d-lt 10;$d++){$freq[$d]=0}
    for($j=[Math]::Max(0,$i-30);$j-lt $i;$j++){$freq[$data[$j].n[0]]++;$freq[$data[$j].n[1]]++;$freq[$data[$j].n[2]]++}
    $combined=@{};for($d=0;$d-lt 10;$d++){$combined[$d]=$pairScores[$d]*0.4+$freq[$d]*0.6}
    $top7=($combined.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
    $a=$data[$i].n;$au=$a|Sort-Object -Unique
    if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
    $testCount++
}
$rate=[math]::Round($hits/$testCount*100,1)
$results+=[pscustomobject]@{method="PairFreq";rate=$rate}
Write-Output "  PairFreq: $rate%"

# Method: Trend-following (if digit trending up, include it)
Write-Output ""
Write-Output "=== TREND FOLLOWING ==="
$hits=0;$testCount=0
for($i=50;$i-lt $total;$i++){
    $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    # Compare last 15 vs last 30 frequency
    $f15=@{};$f30=@{};for($d=0;$d-lt 10;$d++){$f15[$d]=0;$f30[$d]=0}
    for($j=[Math]::Max(0,$i-15);$j-lt $i;$j++){$f15[$data[$j].n[0]]++;$f15[$data[$j].n[1]]++;$f15[$data[$j].n[2]]++}
    for($j=[Math]::Max(0,$i-30);$j-lt $i;$j++){$f30[$data[$j].n[0]]++;$f30[$data[$j].n[1]]++;$f30[$data[$j].n[2]]++}
    for($d=0;$d-lt 10;$d++){
        $rate15=$f15[$d]/15.0; $rate30=$f30[$d]/30.0
        $trend = $rate15 - $rate30  # positive = trending up
        $scores[$d] = $f30[$d] + $trend * 50  # base freq + trend bonus
    }
    $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
    $a=$data[$i].n;$au=$a|Sort-Object -Unique
    if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
    $testCount++
}
$rate=[math]::Round($hits/$testCount*100,1)
$results+=[pscustomobject]@{method="Trend";rate=$rate}
Write-Output "  Trend: $rate%"

Write-Output ""
Write-Output "=== ALL NEW RESULTS ==="
$results | Sort-Object { $_.rate } -Descending | ForEach-Object { Write-Output "  $($_.method) = $($_.rate)%" }
