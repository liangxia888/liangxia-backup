# FC3D Continuous Learning - Background Research
# Goals:
# 1. Find new high win-rate prediction methods
# 2. Optimize existing methods
# 3. Test combinations and ensembles
# 4. Track all results for comparison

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

# Method: Rolling window size optimization
Write-Output "=== WINDOW SIZE OPTIMIZATION ==="
foreach($win in @(20,30,40,50,60,75,100,125,150)){
    $hits=0;$testCount=0
    for($i=$win;$i-lt $total;$i++){
        $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for($j=$i-$win;$j-lt $i;$j++){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
        $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
        $a=$data[$i].n;$au=$a|Sort-Object -Unique
        if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
        $testCount++
    }
    $rate=[math]::Round($hits/$testCount*100,1)
    $results+=[pscustomobject]@{method="Win$win";rate=$rate}
    Write-Output "  Win$win : $rate%"
}

# Method: Weighted digit scoring
Write-Output ""
Write-Output "=== WEIGHTED SCORING ==="
foreach($decay in @(0.9,0.95,0.98,0.99,1.0)){
    $hits=0;$testCount=0
    for($i=50;$i-lt $total;$i++){
        $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){
            $age=$i-$j
            $w=[Math]::Pow($decay,$age)
            $scores[$data[$j].n[0]]+=$w;$scores[$data[$j].n[1]]+=$w;$scores[$data[$j].n[2]]+=$w
        }
        $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
        $a=$data[$i].n;$au=$a|Sort-Object -Unique
        if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
        $testCount++
    }
    $rate=[math]::Round($hits/$testCount*100,1)
    $results+=[pscustomobject]@{method="Decay$decay";rate=$rate}
    Write-Output "  Decay$decay : $rate%"
}

# Method: Exclude recent duplicates
Write-Output ""
Write-Output "=== EXCLUDE RECENT ==="
foreach($exclude in @(1,2,3,5)){
    $hits=0;$testCount=0
    for($i=50;$i-lt $total;$i++){
        $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){
            # Exclude last $exclude periods' digits
            $excluded=$false
            for($e=1;$e-le $exclude;$e++){
                if($j -ge $i-$e){$excluded=$true;break}
            }
            if(-not $excluded){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
        }
        $top7=($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7|%{$_.Key})|Sort-Object
        $a=$data[$i].n;$au=$a|Sort-Object -Unique
        if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
        $testCount++
    }
    $rate=[math]::Round($hits/$testCount*100,1)
    $results+=[pscustomobject]@{method="Exclude$exclude";rate=$rate}
    Write-Output "  Exclude$exclude : $rate%"
}

# Method: Odd/Even balance filter
Write-Output ""
Write-Output "=== ODD/EVEN BALANCE ==="
foreach($target in @("2-1","1-2","balanced")){
    $hits=0;$testCount=0
    for($i=50;$i-lt $total;$i++){
        $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
        $ranked=$scores.GetEnumerator()|Sort-Object Value -Descending
        $allD=($ranked|%{$_.Key})
        
        # Select 7 digits with odd/even preference
        $odds=$allD|Where-Object{$_%2 -eq 1}
        $evens=$allD|Where-Object{$_%2 -eq 0}
        $top7=switch($target){
            "2-1" { @($odds[0..1]+$evens[0..3]+$odds[2]) | Where-Object{$_ -ne $null} | Select-Object -First 7 | Sort-Object }
            "1-2" { @($evens[0..1]+$odds[0..3]+$evens[2]) | Where-Object{$_ -ne $null} | Select-Object -First 7 | Sort-Object }
            "balanced" { $allD[0..6] | Sort-Object }
        }
        $a=$data[$i].n;$au=$a|Sort-Object -Unique
        if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
        $testCount++
    }
    $rate=[math]::Round($hits/$testCount*100,1)
    $results+=[pscustomobject]@{method="OE_$target";rate=$rate}
    Write-Output "  OE_$target : $rate%"
}

# Method: Big/Small balance
Write-Output ""
Write-Output "=== BIG/SMALL BALANCE ==="
foreach($target in @("2big-1small","1big-2small")){
    $hits=0;$testCount=0
    for($i=50;$i-lt $total;$i++){
        $scores=@{};for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
        $ranked=$scores.GetEnumerator()|Sort-Object Value -Descending
        $allD=($ranked|%{$_.Key})
        $bigs=$allD|Where-Object{$_ -ge 5}
        $smalls=$allD|Where-Object{$_ -lt 5}
        $top7=switch($target){
            "2big-1small" { @($bigs[0..3]+$smalls[0..2]) | Where-Object{$_ -ne $null} | Select-Object -First 7 | Sort-Object }
            "1big-2small" { @($smalls[0..3]+$bigs[0..2]) | Where-Object{$_ -ne $null} | Select-Object -First 7 | Sort-Object }
        }
        $a=$data[$i].n;$au=$a|Sort-Object -Unique
        if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hits++}}
        $testCount++
    }
    $rate=[math]::Round($hits/$testCount*100,1)
    $results+=[pscustomobject]@{method="BS_$target";rate=$rate}
    Write-Output "  BS_$target : $rate%"
}

Write-Output ""
Write-Output "=== ALL RESULTS RANKED ==="
$ranked = $results | Sort-Object { $_.rate } -Descending
$n=1
foreach($r in $ranked){
    Write-Output "  $n. $($r.method) = $($r.rate)%"
    $n++
    if($n -gt 15){break}
}
