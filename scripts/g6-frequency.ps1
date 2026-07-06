# FC3D Group6 Frequency Analysis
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

Write-Output "=== GROUP6 7-CODE HIT FREQUENCY ==="
Write-Output "Mode: 1 yuan | Cost: 35/period | Win: 163"
Write-Output ""

# Test rolling G6 with top-7 frequency digits
$g6Hits = @()
$g6Intervals = @()
$lastHit = 0
$periodsSinceHit = 0

for($i=50;$i-lt $total;$i++){
    # Get top 7 digits from last 50 periods
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    $w50=[Math]::Max(0,$i-50)
    for($j=$w50;$j-lt $i;$j++){
        $scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++
    }
    $ranked = $scores.GetEnumerator() | Sort-Object Value -Descending
    $top7 = ($ranked | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
    
    # Check if actual result digits are all in top7
    $a = $data[$i].n
    $au = $a | Sort-Object -Unique
    $actualType = if($au.Count -eq 3){"Zu6"}elseif($au.Count -eq 2){"Zu3"}else{"BaoZi"}
    
    $hit = $false
    if($actualType -eq "Zu6"){
        $ok = $true; foreach($d in $au){if($top7 -notcontains $d){$ok=$false}}
        if($ok){$hit = $true}
    }
    
    $periodsSinceHit++
    if($hit){
        $g6Hits += @{period=$data[$i].period; idx=$i; interval=$periodsSinceHit; digits="$($a[0])$($a[1])$($a[2])"; top7=$top7}
        $g6Intervals += $periodsSinceHit
        $periodsSinceHit = 0
    }
}

$hitCount = $g6Hits.Count
$testPeriods = $total - 50
$hitRate = [math]::Round($hitCount/$testPeriods*100,1)
$avgInterval = if($g6Intervals.Count -gt 0){[math]::Round(($g6Intervals | Measure-Object -Average).Average,1)}else{0}
$maxInterval = if($g6Intervals.Count -gt 0){($g6Intervals | Measure-Object -Maximum).Maximum}else{0}

Write-Output "Results ($testPeriods periods):"
Write-Output "  G6 hits: $hitCount / $testPeriods = $hitRate%"
Write-Output "  Avg interval: $avgInterval periods"
Write-Output "  Max interval: $maxInterval periods"
Write-Output ""

# Interval distribution
Write-Output "--- INTERVAL DISTRIBUTION ---"
$intDist = @{}; for($k=1;$k-lt 15;$k++){$intDist[$k]=0}
foreach($iv in $g6Intervals){if($iv -le 14){$intDist[$iv]++}else{$intDist[14]++}}
for($k=1;$k-lt 15;$k++){
    $bar = "#" * $intDist[$k]
    Write-Output "  $k periods: $($intDist[$k]) $bar"
}

Write-Output ""

# Profit analysis per N periods
Write-Output "--- PROFIT PER N PERIODS ---"
foreach($n in @(4,10,20)){
    $expectedHits = [math]::Round($hitRate/100 * $n, 1)
    $cost = $n * 35
    $win = [math]::Round($expectedHits * 163, 0)
    $profit = $win - $cost
    Write-Output "  ${n} periods: ~$expectedHits hits | cost=$cost | win=$win | profit=$profit"
}

Write-Output ""

# Rolling window: check 4-period windows
Write-Output "--- 4-PERIOD WINDOW ANALYSIS ---"
$windows=0;$winHits=0;$maxHitsIn4=0
for($i=0;$i-lt $g6Hits.Count-1;$i++){
    # Count hits in each rolling 4-period window
}
# Better: count hits per 4 consecutive test periods
$hitArray = @()
for($i=50;$i-lt $total;$i++){
    $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
    for($j=[Math]::Max(0,$i-50);$j-lt $i;$j++){$scores[$data[$j].n[0]]++;$scores[$data[$j].n[1]]++;$scores[$data[$j].n[2]]++}
    $top7 = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 7 | ForEach-Object { $_.Key }) | Sort-Object
    $a = $data[$i].n; $au = $a | Sort-Object -Unique
    $hit = $false
    if($au.Count -eq 3){$ok=$true;foreach($d in $au){if($top7 -notcontains $d){$ok=$false}};if($ok){$hit=$true}}
    $hitArray += $hit
}

$w4good=0;$w4total=0
for($i=0;$i-lt $hitArray.Count-3;$i++){
    $w4total++
    $hitsIn4 = 0
    for($j=$i;$j-lt $i+4;$j++){if($hitArray[$j]){$hitsIn4++}}
    if($hitsIn4 -ge 1){$w4good++}
}
Write-Output "  4-period windows with >=1 hit: $w4good / $w4total = $([math]::Round($w4good/$w4total*100,1))%"

$w10good=0;$w10total=0
for($i=0;$i-lt $hitArray.Count-9;$i++){
    $w10total++
    $hitsIn10 = 0
    for($j=$i;$j-lt $i+10;$j++){if($hitArray[$j]){$hitsIn10++}}
    if($hitsIn10 -ge 2){$w10good++}
}
Write-Output "  10-period windows with >=2 hits: $w10good / $w10total = $([math]::Round($w10good/$w10total*100,1))%"

$w20good=0;$w20total=0
for($i=0;$i-lt $hitArray.Count-19;$i++){
    $w20total++
    $hitsIn20 = 0
    for($j=$i;$j-lt $i+20;$j++){if($hitArray[$j]){$hitsIn20++}}
    if($hitsIn20 -ge 5){$w20good++}
}
Write-Output "  20-period windows with >=5 hits: $w20good / $w20total = $([math]::Round($w20good/$w20total*100,1))%"

Write-Output ""
Write-Output "--- SAMPLE HITS (last 10) ---"
$last10 = $g6Hits | Select-Object -Last 10
foreach($h in $last10){
    Write-Output "  $($h.period) = $($h.digits) | interval=$($h.interval) | top7=$($h.top7 -join ',')"
}
