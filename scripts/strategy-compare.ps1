# FC3D Strategy Comparison - Fixed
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

# Pre-compute all picks for each position
function Get-TopPicks($idx, $count) {
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w50=[Math]::Max(0,$idx-50); $w100=[Math]::Max(0,$idx-100)
    for($j=$w50;$j-lt $idx;$j++){$scores[$data[$j].n[0]]+=2;$scores[$data[$j].n[1]]+=2;$scores[$data[$j].n[2]]+=2}
    for($j=$w100;$j-lt $idx;$j++){$scores[$data[$j].n[0]]+=1;$scores[$data[$j].n[1]]+=1;$scores[$data[$j].n[2]]+=1}
    
    $allCombos = @()
    for($b=0;$b-lt 10;$b++){for($s=0;$s-lt 10;$s++){for($g=0;$g-lt 10;$g++){
        $sc = $scores[$b]+$scores[$s]+$scores[$g]
        $allCombos += [pscustomobject]@{n="$b$s$g";s=$sc;b=$b;shi=$s;g=$g}
    }}}
    return ($allCombos | Sort-Object {$_.s} -Descending | Select-Object -First $count)
}

$plans = @(
    [pscustomobject]@{name="A:150+G6+G3"; nS=150; nG6=1; nG3=1; cost=19.7},
    [pscustomobject]@{name="B:200+2G6+G3"; nS=200; nG6=2; nG3=1; cost=28.2},
    [pscustomobject]@{name="C:300+3G6+2G3"; nS=300; nG6=3; nG3=2; cost=41.1},
    [pscustomobject]@{name="D:400+G6+G3"; nS=400; nG6=1; nG3=1; cost=48.7},
    [pscustomobject]@{name="E:500pure"; nS=500; nG6=0; nG3=0; cost=50.0}
)

Write-Output "=== STRATEGY COMPARISON ==="
Write-Output ""

foreach ($plan in $plans) {
    $totalPnl=0; $maxLoss=0; $wins=0; $g6hits=0; $g3hits=0; $periods=0; $winPeriods=0
    
    for($i=100;$i-lt $total;$i++){
        $top = Get-TopPicks $i $plan.nS
        $pickNums = $top | ForEach-Object { $_.n }
        
        $a = $data[$i].n
        $actual = "$($a[0])$($a[1])$($a[2])"
        $au = $a | Sort-Object -Unique
        $actualType = if($au.Count -eq 3){"Zu6"}elseif($au.Count -eq 2){"Zu3"}else{"BaoZi"}
        
        $pnl = -$plan.cost
        $won = $false
        
        if ($pickNums -contains $actual) { $pnl += 98; $wins++; $won=$true }
        
        if ($plan.nG6 -gt 0 -and $actualType -eq "Zu6") {
            $g6set = ($top | Select-Object -First 7 | ForEach-Object { [int]$_.n[0] }) | Sort-Object -Unique
            $ok = $true; foreach($d in $au){if($g6set -notcontains $d){$ok=$false}}
            if($ok){$pnl += 16.3*$plan.nG6; $g6hits++; $won=$true}
        }
        
        if ($plan.nG3 -gt 0 -and $actualType -eq "Zu3") {
            $g3set = ($top | Select-Object -First 4 | ForEach-Object { [int]$_.n[0] }) | Sort-Object -Unique
            $counts = @{}; foreach($d in $a){if(-not $counts.ContainsKey($d)){$counts[$d]=0};$counts[$d]++}
            $pair=-1;$single=-1; foreach($k in $counts.Keys){if($counts[$k]-eq 2){$pair=$k}else{$single=$k}}
            if($g3set -contains $pair -and $g3set -contains $single){$pnl += 32.6*$plan.nG3; $g3hits++; $won=$true}
        }
        
        $totalPnl += $pnl
        if($pnl -lt $maxLoss){$maxLoss=$pnl}
        if($won){$winPeriods++}
        $periods++
    }
    
    Write-Output "$($plan.name) | cost=$($plan.cost)"
    Write-Output "  total_pnl=$([math]::Round($totalPnl,0)) | avg=$([math]::Round($totalPnl/$periods,2))/period"
    Write-Output "  straight=$wins g6=$g6hits g3=$g3hits | win_rate=$([math]::Round($winPeriods/$periods*100,1))%"
    Write-Output "  max_single_loss=$([math]::Round($maxLoss,1))"
    Write-Output ""
}
