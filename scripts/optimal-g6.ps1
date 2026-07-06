# FC3D Budget Optimization - More Group6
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

function Get-DigitSets($idx) {
    # Return multiple 7-digit sets with different strategies
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w50=[Math]::Max(0,$idx-50)
    for($j=$w50;$j-lt $idx;$j++){$scores[$data[$j].n[0]]+=2;$scores[$data[$j].n[1]]+=2;$scores[$data[$j].n[2]]+=2}
    
    $ranked = $scores.GetEnumerator() | Sort-Object Value -Descending
    $all = ($ranked | ForEach-Object { $_.Key })
    
    $sets = @()
    # Set 1: top 7
    $sets += ,($all[0..6] | Sort-Object)
    # Set 2: top 5 + bottom 2
    $sets += ,(@($all[0..4] + $all[8..9]) | Sort-Object)
    # Set 3: top 3 + mid 4
    $sets += ,(@($all[0..2] + $all[5..8]) | Sort-Object)
    # Set 4: even/odd split
    $evens = @(); $odds = @()
    for($d=0;$d-lt 10;$d++){if($d%2 -eq 0){$evens+=$d}else{$odds+=$d}}
    $sets += ,($evens | Sort-Object)
    $sets += ,($odds | Sort-Object)
    # Set 5: shifted
    $sets += ,(@($all[1..7]) | Sort-Object)
    # Set 6: alternate
    $alt = @(); for($k=0;$k-lt 10;$k+=2){$alt+=$all[$k]}
    while($alt.Count -lt 7){$alt += $all[($alt.Count*2+1) % 10]}
    $sets += ,($alt[0..6] | Sort-Object)
    
    return $sets
}

Write-Output "=== GROUP6 ALLOCATION TEST ==="
Write-Output ""

foreach ($plan in @(
    @{name="150S+1G6+1G3"; nS=150; nG6=1; nG3=1; cost=19.7},
    @{name="150S+3G6+1G3"; nS=150; nG6=3; nG3=1; cost=26.7},
    @{name="150S+5G6+2G3"; nS=150; nG6=5; nG3=2; cost=34.9},
    @{name="150S+7G6+2G3"; nS=150; nG6=7; nG3=2; cost=41.9},
    @{name="150S+10G6+3G3"; nS=150; nG6=10; nG3=3; cost=53.6},
    @{name="150S+10G6+0G3"; nS=150; nG6=10; nG3=0; cost=50.0}
)) {
    $totalPnl=0; $maxLoss=0; $wins=0; $g6hits=0; $g3hits=0; $periods=0; $winPeriods=0
    
    for($i=100;$i-lt $total;$i++){
        # Generate straight picks
        $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        $w50=[Math]::Max(0,$i-50); $w100=[Math]::Max(0,$i-100)
        for($j=$w50;$j-lt $i;$j++){$scores[$data[$j].n[0]]+=2;$scores[$data[$j].n[1]]+=2;$scores[$data[$j].n[2]]+=2}
        for($j=$w100;$j-lt $i;$j++){$scores[$data[$j].n[0]]+=1;$scores[$data[$j].n[1]]+=1;$scores[$data[$j].n[2]]+=1}
        
        $allCombos = @()
        for($b=0;$b-lt 10;$b++){for($s=0;$s-lt 10;$s++){for($g=0;$g-lt 10;$g++){
            $allCombos += [pscustomobject]@{n="$b$s$g";s=$scores[$b]+$scores[$s]+$scores[$g]}
        }}}
        $top = $allCombos | Sort-Object {$_.s} -Descending | Select-Object -First $plan.nS
        $pickNums = $top | ForEach-Object { $_.n }
        
        $a = $data[$i].n
        $actual = "$($a[0])$($a[1])$($a[2])"
        $au = $a | Sort-Object -Unique
        $actualType = if($au.Count -eq 3){"Zu6"}elseif($au.Count -eq 2){"Zu3"}else{"BaoZi"}
        
        $pnl = -$plan.cost
        $won = $false
        
        # Straight
        if ($pickNums -contains $actual) { $pnl += 98; $wins++; $won=$true }
        
        # Group6 - multiple sets
        $g6sets = Get-DigitSets $i
        $g6ToUse = [Math]::Min($plan.nG6, $g6sets.Count)
        for($g=0;$g-lt $g6ToUse;$g++){
            if($actualType -eq "Zu6"){
                $ok = $true; foreach($d in $au){if($g6sets[$g] -notcontains $d){$ok=$false}}
                if($ok){$pnl += 16.3; $g6hits++; $won=$true; break}
            }
        }
        
        # Group3
        if($plan.nG3 -gt 0 -and $actualType -eq "Zu3"){
            $ranked = $scores.GetEnumerator() | Sort-Object Value -Descending
            $g3digits = ($ranked | Select-Object -First 6 | ForEach-Object { $_.Key })
            $counts = @{}; foreach($d in $a){if(-not $counts.ContainsKey($d)){$counts[$d]=0};$counts[$d]++}
            $pair=-1;$single=-1; foreach($k in $counts.Keys){if($counts[$k]-eq 2){$pair=$k}else{$single=$k}}
            if($g3digits -contains $pair -and $g3digits -contains $single){$pnl += 32.6; $g3hits++; $won=$true}
        }
        
        $totalPnl += $pnl
        if($pnl -lt $maxLoss){$maxLoss=$pnl}
        if($won){$winPeriods++}
        $periods++
    }
    
    $avg = [math]::Round($totalPnl/$periods,2)
    $wr = [math]::Round($winPeriods/$periods*100,1)
    Write-Output "$($plan.name) | cost=$($plan.cost) | avg=$avg | win=$wr% | s=$wins g6=$g6hits g3=$g3hits | maxloss=$([math]::Round($maxLoss,1))"
}

Write-Output ""
Write-Output "=== BEST: maximize Group6 coverage within 50 budget ==="
