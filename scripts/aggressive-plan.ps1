# FC3D Aggressive Strategy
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

Write-Output "=== AGGRESSIVE 50 BUDGET PLANS ==="
Write-Output ""

# Plans with full 50 budget
$plans = @(
    @{name="A:383直+3G6+1G3"; nS=383; g6x=3; g3x=1; cost=50.0},
    @{name="B:300直+4G6+2G3"; nS=300; g6x=4; g3x=2; cost=50.0},
    @{name="C:200直+6G6+3G3"; nS=200; g6x=6; g3x=3; cost=50.6},
    @{name="D:150直+8G6+3G3"; nS=150; g6x=8; g3x=3; cost=52.1},
    @{name="E:100直+10G6+4G3"; nS=100; g6x=10; g3x=4; cost=52.8},
    @{name="F:0直+14G6+2G3"; nS=0; g6x=14; g3x=2; cost=51.4}
)

foreach ($plan in $plans) {
    $totalPnl=0; $maxLoss=0; $wins=0; $g6hits=0; $g3hits=0; $periods=0; $winPeriods=0
    
    for($i=100;$i-lt $total;$i++){
        $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        $w50=[Math]::Max(0,$i-50); $w100=[Math]::Max(0,$i-100)
        for($j=$w50;$j-lt $i;$j++){$scores[$data[$j].n[0]]+=2;$scores[$data[$j].n[1]]+=2;$scores[$data[$j].n[2]]+=2}
        for($j=$w100;$j-lt $i;$j++){$scores[$data[$j].n[0]]+=1;$scores[$data[$j].n[1]]+=1;$scores[$data[$j].n[2]]+=1}
        
        $a = $data[$i].n
        $actual = "$($a[0])$($a[1])$($a[2])"
        $au = $a | Sort-Object -Unique
        $actualType = if($au.Count -eq 3){"Zu6"}elseif($au.Count -eq 2){"Zu3"}else{"BaoZi"}
        
        $pnl = -$plan.cost
        $won = $false
        
        # Straight picks
        if ($plan.nS -gt 0) {
            $allCombos = @()
            for($b=0;$b-lt 10;$b++){for($s=0;$s-lt 10;$s++){for($g=0;$g-lt 10;$g++){
                $allCombos += [pscustomobject]@{n="$b$s$g";s=$scores[$b]+$scores[$s]+$scores[$g]}
            }}}
            $top = $allCombos | Sort-Object {$_.s} -Descending | Select-Object -First $plan.nS
            $pickNums = $top | ForEach-Object { $_.n }
            if ($pickNums -contains $actual) { $pnl += 98; $wins++; $won=$true }
        }
        
        # Group6 x N - use ranked digits for each set
        $ranked = $scores.GetEnumerator() | Sort-Object Value -Descending
        $allDigits = ($ranked | ForEach-Object { $_.Key })
        
        for($g=0;$g-lt $plan.g6x;$g++){
            if($actualType -eq "Zu6"){
                # Different digit sets for each G6
                $g6set = switch($g) {
                    0 { $allDigits[0..6] }
                    1 { @($allDigits[0..4] + $allDigits[8..9]) }
                    2 { @($allDigits[0..2] + $allDigits[5..8]) }
                    3 { @($allDigits[1..7]) }
                    4 { @($allDigits[0..3] + $allDigits[7..9]) }
                    5 { @($allDigits[2..8]) }
                    6 { @($allDigits[0..1] + $allDigits[4..8]) }
                    7 { @($allDigits[3..9]) }
                    8 { @($allDigits[0..5] + $allDigits[9]) }
                    9 { @($allDigits[0..2] + $allDigits[6..9]) }
                    default { $allDigits[0..6] }
                }
                $g6set = $g6set | Sort-Object -Unique
                if($g6set.Count -ge 7){
                    $g6set = $g6set[0..6]
                }
                $ok = $true; foreach($d in $au){if($g6set -notcontains $d){$ok=$false}}
                if($ok){$pnl += 16.3; $g6hits++; $won=$true}
            }
        }
        
        # Group3
        if($plan.g3x -gt 0 -and $actualType -eq "Zu3"){
            $g3digits = $allDigits[0..5]
            $counts = @{}; foreach($d in $a){if(-not $counts.ContainsKey($d)){$counts[$d]=0};$counts[$d]++}
            $pair=-1;$single=-1; foreach($k in $counts.Keys){if($counts[$k]-eq 2){$pair=$k}else{$single=$k}}
            if($g3digits -contains $pair -and $g3digits -contains $single){$pnl += 32.6*$plan.g3x; $g3hits+=$plan.g3x; $won=$true}
        }
        
        $totalPnl += $pnl
        if($pnl -lt $maxLoss){$maxLoss=$pnl}
        if($won){$winPeriods++}
        $periods++
    }
    
    $avg = [math]::Round($totalPnl/$periods,2)
    $wr = [math]::Round($winPeriods/$periods*100,1)
    $monthly = [math]::Round($avg*30,0)
    Write-Output "$($plan.name) | cost=$($plan.cost)"
    Write-Output "  avg=$avg/period | monthly=$monthly | win=$wr% | s=$wins g6=$g6hits g3=$g3hits"
    Write-Output "  max_single_loss=$([math]::Round($maxLoss,1))"
    Write-Output ""
}
