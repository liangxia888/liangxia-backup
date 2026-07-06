# FC3D Test Number Analysis - 100 periods
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-shiji.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d)(\d)(\d),(\d)(\d)(\d)$') {
        $data += @{
            period = [int]$matches[1]
            kj = @([int]$matches[2],[int]$matches[3],[int]$matches[4])
            sj = @([int]$matches[5],[int]$matches[6],[int]$matches[7])
        }
    }
}
$data = $data | Sort-Object { $_.period }
$total = $data.Count

Write-Output "=== TEST NUMBER ANALYSIS ($total periods) ==="
Write-Output ""

# 1. Position match
Write-Output "--- 1. POSITION MATCH ---"
for ($pos=0;$pos-lt 3;$pos++) {
    $match=0; foreach($d in $data){if($d.sj[$pos]-eq $d.kj[$pos]){$match++}}
    Write-Output "  Pos $pos : $match / $total = $([math]::Round($match/$total*100,1))%"
}

# 2. Digit overlap
Write-Output ""
Write-Output "--- 2. DIGIT OVERLAP (any position) ---"
$oc = @{}; for($i=0;$i-lt 4;$i++){$oc[$i]=0}
foreach ($d in $data) {
    $ss = @($d.sj[0],$d.sj[1],$d.sj[2]) | Sort-Object -Unique
    $ks = @($d.kj[0],$d.kj[1],$d.kj[2]) | Sort-Object -Unique
    $ov = 0; foreach($s in $ss){if($ks -contains $s){$ov++}}
    $oc[$ov]++
}
Write-Output "  0: $($oc[0]) ($([math]::Round($oc[0]/$total*100,1))%)"
Write-Output "  1: $($oc[1]) ($([math]::Round($oc[1]/$total*100,1))%)"
Write-Output "  2: $($oc[2]) ($([math]::Round($oc[2]/$total*100,1))%)"
Write-Output "  3: $($oc[3]) ($([math]::Round($oc[3]/$total*100,1))%)"

# 3. Sum diff
Write-Output ""
Write-Output "--- 3. SUM DIFF (actual - test) ---"
$sumDiffs = @()
foreach ($d in $data) {
    $ts = $d.sj[0]+$d.sj[1]+$d.sj[2]
    $ks = $d.kj[0]+$d.kj[1]+$d.kj[2]
    $sumDiffs += ($ks - $ts)
}
$avgDiff = ($sumDiffs | Measure-Object -Average).Average
$within3 = ($sumDiffs | Where-Object { [Math]::Abs($_) -le 3 }).Count
$within5 = ($sumDiffs | Where-Object { [Math]::Abs($_) -le 5 }).Count
Write-Output "  Avg diff: $([math]::Round($avgDiff,2))"
Write-Output "  Within +/-3: $within3 / $total = $([math]::Round($within3/$total*100,1))%"
Write-Output "  Within +/-5: $within5 / $total = $([math]::Round($within5/$total*100,1))%"

# 4. Test+Transition predictor
Write-Output ""
Write-Output "--- 4. TEST+TRANSITION ---"
$correct=0; $posHits=0
for($i=1;$i-lt $data.Count;$i++){
    $pred=@(-1,-1,-1)
    for($p=0;$p-lt 3;$p++){
        $diff=$data[$i-1].kj[$p]-$data[$i-1].sj[$p]
        $pred[$p]=($data[$i].sj[$p]+$diff) % 10
        if($pred[$p]-lt 0){$pred[$p]+=10}
    }
    $pc=0; for($p=0;$p-lt 3;$p++){if($pred[$p]-eq $data[$i].kj[$p]){$pc++}}
    if($pc-ge 1){$correct++}
    $posHits+=$pc
}
Write-Output "  >=1 pos: $correct / $($data.Count-1) = $([math]::Round($correct/($data.Count-1)*100,1))%"
Write-Output "  Total pos hits: $posHits / $(($data.Count-1)*3) = $([math]::Round($posHits/(($data.Count-1)*3)*100,1))%"

# 5. Test digits as Group6
Write-Output ""
Write-Output "--- 5. TEST GROUP6 ---"
$correct=0
foreach($d in $data){
    $set=@($d.sj[0],$d.sj[1],$d.sj[2])
    $ku=@($d.kj[0],$d.kj[1],$d.kj[2])|Sort-Object -Unique
    $ok=$true; foreach($k in $ku){if($set -notcontains $k){$ok=$false;break}}
    if($ok){$correct++}
}
Write-Output "  Cover: $correct / $total = $([math]::Round($correct/$total*100,1))%"

# 6. Test digits + 1 random as Group4
Write-Output ""
Write-Output "--- 6. TEST+1 EXTEND ---"
foreach ($ext in @(1,2,3,4)) {
    $correct=0
    foreach($d in $data){
        $set=@($d.sj[0],$d.sj[1],$d.sj[2])
        # Add top $ext frequent digits from historical
        $allFreq = @{}; for($dd=0;$dd-lt 10;$dd++){$allFreq[$dd]=0}
        for($ii=[Math]::Max(0,$data.IndexOf($d)-50);$ii-lt $data.IndexOf($d);$ii++){
            if($ii-ge 0){$allFreq[$data[$ii].kj[0]]++;$allFreq[$data[$ii].kj[1]]++;$allFreq[$data[$ii].kj[2]]++}
        }
        $topExt = ($allFreq.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First $ext).Key
        foreach($t in $topExt){if($set -notcontains $t){$set+=$t}}
        $ku=@($d.kj[0],$d.kj[1],$d.kj[2])|Sort-Object -Unique
        $ok=$true; foreach($k in $ku){if($set -notcontains $k){$ok=$false;break}}
        if($ok){$correct++}
    }
    Write-Output "  Test+$ext freq: $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# 7. Compare with pure freq50
Write-Output ""
Write-Output "--- 7. BASELINE: PURE FREQ50 ---"
$correct5=0;$correct6=0;$correct7=0
for($i=50;$i-lt $data.Count;$i++){
    $freq=@{}; for($d=0;$d-lt 10;$d++){$freq[$d]=0}
    for($j=$i-50;$j-lt $i;$j++){
        $freq[$data[$j].kj[0]]++;$freq[$data[$j].kj[1]]++;$freq[$data[$j].kj[2]]++
    }
    $top5=($freq.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 5).Key
    $top6=($freq.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 6).Key
    $top7=($freq.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First 7).Key
    $ku=@($data[$i].kj[0],$data[$i].kj[1],$data[$i].kj[2])|Sort-Object -Unique
    $ok5=$true;$ok6=$true;$ok7=$true
    foreach($k in $ku){if($top5 -notcontains $k){$ok5=$false};if($top6 -notcontains $k){$ok6=$false};if($top7 -notcontains $k){$ok7=$false}}
    if($ok5){$correct5++};if($ok6){$correct6++};if($ok7){$correct7++}
}
$testCount=$data.Count-50
Write-Output "  Freq50-5: $correct5 / $testCount = $([math]::Round($correct5/$testCount*100,1))%"
Write-Output "  Freq50-6: $correct6 / $testCount = $([math]::Round($correct6/$testCount*100,1))%"
Write-Output "  Freq50-7: $correct7 / $testCount = $([math]::Round($correct7/$testCount*100,1))%"

Write-Output ""
Write-Output "=== CONCLUSION ==="
Write-Output "Test number has limited predictive value"
