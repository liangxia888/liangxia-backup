# FC3D Optimal Strategy Backtest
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

Write-Output "=== FC3D OPTIMAL STRATEGY BACKTEST ==="
Write-Output "Data: $total periods"
Write-Output ""

# 1. Type distribution
$zu6=0;$zu3=0;$baozi=0
foreach ($d in $data) {
    $u = ($d.n | Sort-Object -Unique).Count
    if ($u -eq 3) { $zu6++ } elseif ($u -eq 2) { $zu3++ } else { $baozi++ }
}
Write-Output "--- TYPE DISTRIBUTION ---"
Write-Output "  Zu6: $zu6 / $total = $([math]::Round($zu6/$total*100,1))%"
Write-Output "  Zu3: $zu3 / $total = $([math]::Round($zu3/$total*100,1))%"
Write-Output "  BaoZi: $baozi / $total = $([math]::Round($baozi/$total*100,1))%"
Write-Output ""

# 2. Simulate different strategies
# Strategy: Buy N straight picks + 1 Group6-7 + 1 Group3-4
# Cost = N*0.1 + 3.5 + 1.2 = N*0.1 + 4.7
# Win straight: 98, Win Group6: 16.3, Win Group3: 32.6

# Generate picks using multi-window frequency
function Get-Picks($hist, $histTotal, $count) {
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w50 = [Math]::Max(0, $histTotal-50)
    $w100 = [Math]::Max(0, $histTotal-100)
    for($i=$w50;$i-lt $histTotal;$i++){$scores[$hist[$i].n[0]]+=2;$scores[$hist[$i].n[1]]+=2;$scores[$hist[$i].n[2]]+=2}
    for($i=$w100;$i-lt $histTotal;$i++){$scores[$hist[$i].n[0]]+=1;$scores[$hist[$i].n[1]]+=1;$scores[$hist[$i].n[2]]+=1}
    $ranked = $scores.GetEnumerator() | Sort-Object Value -Descending
    $top = ($ranked | Select-Object -First 7).Key
    
    # Generate top N combos
    $combos = @()
    for($b=0;$b-lt 10;$b++){
        for($s=0;$s-lt 10;$s++){
            for($g=0;$g-lt 10;$g++){
                $score = $scores[$b] + $scores[$s] + $scores[$g]
                $combos += @{n="$b$s$g";s=$score;b=$b;shi=$s;g=$g}
            }
        }
    }
    return ($combos | Sort-Object {$_.s} -Descending | Select-Object -First $count)
}

# Backtest: rolling 100-period window
Write-Output "--- STRATEGY BACKTEST (rolling) ---"
Write-Output "Format: N_straight | cost | profit | ROI | hit_rate"
Write-Output ""

foreach ($nStraight in @(50, 80, 100, 120, 150)) {
    $totalCost=0; $totalWin=0; $hits=0; $periods=0
    for($i=100;$i-lt $total;$i++){
        $hist = $data[0..($i-1)]
        $picks = Get-Picks $hist $i $nStraight
        $pickNums = $picks | ForEach-Object { $_.n }
        
        $actual = "$($data[$i].n[0])$($data[$i].n[1])$($data[$i].n[2])"
        $actualUnique = ($data[$i].n | Sort-Object -Unique).Count
        $actualType = if($actualUnique -eq 3){"Zu6"}elseif($actualUnique -eq 2){"Zu3"}else{"BaoZi"}
        
        $cost = $nStraight * 0.1 + 3.5 + 1.2
        $win = 0
        
        # Check straight
        if ($pickNums -contains $actual) { $win += 98; $hits++ }
        
        # Check Group6-7
        $g6set = ($picks | Select-Object -First 7 | ForEach-Object { [int]$_.n[0] }) | Sort-Object -Unique
        if ($actualType -eq "Zu6") {
            $au = $data[$i].n | Sort-Object -Unique
            $ok = $true; foreach($a in $au){if($g6set -notcontains $a){$ok=$false}}
            if($ok){$win += 16.3}
        }
        
        # Check Group3-4
        $g3set = ($picks | Select-Object -First 4 | ForEach-Object { [int]$_.n[0] }) | Sort-Object -Unique
        if ($actualType -eq "Zu3") {
            $pairDigit = -1; $singleDigit = -1
            $counts = @{}; foreach($d in $data[$i].n){if(-not $counts.ContainsKey($d)){$counts[$d]=0};$counts[$d]++}
            foreach($k in $counts.Keys){if($counts[$k]-eq 2){$pairDigit=$k}else{$singleDigit=$k}}
            if($g3set -contains $pairDigit -and $g3set -contains $singleDigit){$win += 32.6}
        }
        
        $totalCost += $cost
        $totalWin += $win
        $periods++
    }
    
    $profit = $totalWin - $totalCost
    $roi = [math]::Round($profit/$totalCost*100,1)
    $hitRate = [math]::Round($hits/$periods*100,1)
    Write-Output "  $nStraight picks | cost=$([math]::Round($totalCost,0)) | profit=$([math]::Round($profit,0)) | ROI=$roi% | straight_hit=$hitRate%"
}

Write-Output ""

# 3. Optimal: find best N
Write-Output "--- OPTIMAL ANALYSIS ---"
Write-Output "Goal: maximize profit while maintaining positive ROI"
Write-Output ""

# Calculate expected value per bet type
$zu6Rate = $zu6/$total
$zu3Rate = $zu3/$total
$baoziRate = $baozi/$total

Write-Output "Expected values (per period):"
Write-Output "  Group6-7 hit rate: ~$([math]::Round(0.875*$zu6Rate*100,1))% (covers 87.5% of Zu6)"
Write-Output "  Group3-4 hit rate: ~$([math]::Round(0.2*$zu3Rate*100,1))% (covers 20% of Zu3)"
Write-Output "  Group6 EV: $([math]::Round(0.875*$zu6Rate*16.3 - 3.5, 2))元"
Write-Output "  Group3 EV: $([math]::Round(0.2*$zu3Rate*32.6 - 1.2, 2))元"
Write-Output ""

# Straight EV depends on N picks
for($n=50;$n-lt 200;$n+=10){
    $cost = $n * 0.1
    $hitProb = $n / 1000.0
    $ev = $hitProb * 98 - $cost
    $totalEV = $ev + (0.875*$zu6Rate*16.3 - 3.5) + (0.2*$zu3Rate*32.6 - 1.2)
    if($n % 30 -eq 0 -or $n -eq 100){
        Write-Output "  $n picks: straight_EV=$([math]::Round($ev,2)) total_EV=$([math]::Round($totalEV,2))"
    }
}
