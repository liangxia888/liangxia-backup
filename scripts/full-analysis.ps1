# 福彩3D 150期综合规律分析
$ErrorActionPreference = "SilentlyContinue"

# Load 150 periods
$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }
$total = $data.Count
Write-Output "=== $total periods: $($data[0].period) - $($data[$total-1].period) ==="
Write-Output ""

# === 1. SUM ANALYSIS (和值) ===
Write-Output "===== 1. SUM ANALYSIS ====="
$sumFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $sum = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    if (-not $sumFreq.ContainsKey($sum)) { $sumFreq[$sum] = 0 }
    $sumFreq[$sum]++
}
$topSums = $sumFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
foreach ($s in $topSums) {
    $pct = [math]::Round($s.Value / $total * 100, 1)
    $bar = "#" * [math]::Min(30, [math]::Round($s.Value / $total * 50))
    Write-Output "  Sum$($s.Key): $($s.Value)x ($pct%) $bar"
}

# Sum trend - last 20 periods
Write-Output ""
Write-Output "Sum trend (last 20):"
$last20Sums = @()
for ($i = $total - 20; $i -lt $total; $i++) {
    $sum = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    $last20Sums += $sum
}
Write-Output "  $($last20Sums -join ',')"
$avgSum = [math]::Round(($last20Sums | Measure-Object -Average).Average, 1)
Write-Output "  Average: $avgSum"
Write-Output ""

# === 2. SPAN ANALYSIS (跨度) ===
Write-Output "===== 2. SPAN ANALYSIS ====="
$spanFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $span = ($data[$i].n | Measure-Object -Maximum).Maximum - ($data[$i].n | Measure-Object -Minimum).Minimum
    if (-not $spanFreq.ContainsKey($span)) { $spanFreq[$span] = 0 }
    $spanFreq[$span]++
}
$topSpans = $spanFreq.GetEnumerator() | Sort-Object Value -Descending
foreach ($s in $topSpans) {
    $pct = [math]::Round($s.Value / $total * 100, 1)
    Write-Output "  Span$($s.Key): $($s.Value)x ($pct%)"
}
Write-Output ""

# === 3. ODD/EVEN PATTERNS ===
Write-Output "===== 3. ODD/EVEN PATTERNS ====="
$oeFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $odd = ($data[$i].n | Where-Object { $_ % 2 -eq 1 }).Count
    $even = 3 - $odd
    $key = "${odd}O${even}E"
    if (-not $oeFreq.ContainsKey($key)) { $oeFreq[$key] = 0 }
    $oeFreq[$key]++
}
$topOE = $oeFreq.GetEnumerator() | Sort-Object Value -Descending
foreach ($s in $topOE) {
    $pct = [math]::Round($s.Value / $total * 100, 1)
    Write-Output "  $($s.Key): $($s.Value)x ($pct%)"
}

# OE transition patterns
Write-Output ""
Write-Output "OE transitions (current -> next):"
$oeTrans = @{}
for ($i = 0; $i -lt $total - 1; $i++) {
    $curOdd = ($data[$i].n | Where-Object { $_ % 2 -eq 1 }).Count
    $curKey = "${curOdd}O$(3-$curOdd)E"
    $nextOdd = ($data[$i+1].n | Where-Object { $_ % 2 -eq 1 }).Count
    $nextKey = "${nextOdd}O$(3-$nextOdd)E"
    $transKey = "$curKey->$nextKey"
    if (-not $oeTrans.ContainsKey($transKey)) { $oeTrans[$transKey] = 0 }
    $oeTrans[$transKey]++
}
$topOETrans = $oeTrans.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8
foreach ($t in $topOETrans) {
    $pct = [math]::Round($t.Value / ($total-1) * 100, 1)
    Write-Output "  $($t.Key): $($t.Value)x ($pct%)"
}
Write-Output ""

# === 4. BIG/SMALL PATTERNS ===
Write-Output "===== 4. BIG/SMALL PATTERNS ====="
$bsFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $big = ($data[$i].n | Where-Object { $_ -ge 5 }).Count
    $small = 3 - $big
    $key = "${big}B${small}S"
    if (-not $bsFreq.ContainsKey($key)) { $bsFreq[$key] = 0 }
    $bsFreq[$key]++
}
$topBS = $bsFreq.GetEnumerator() | Sort-Object Value -Descending
foreach ($s in $topBS) {
    $pct = [math]::Round($s.Value / $total * 100, 1)
    Write-Output "  $($s.Key): $($s.Value)x ($pct%)"
}
Write-Output ""

# === 5. REPEAT PATTERNS (重号) ===
Write-Output "===== 5. REPEAT PATTERNS ====="
$repeatCount = 0
$repeatPos = @(0,0,0)
for ($i = 1; $i -lt $total; $i++) {
    $hasRepeat = $false
    for ($pos = 0; $pos -lt 3; $pos++) {
        if ($data[$i].n[$pos] -eq $data[$i-1].n[$pos]) {
            $repeatPos[$pos]++
            $hasRepeat = $true
        }
    }
    if ($hasRepeat) { $repeatCount++ }
}
Write-Output "  Periods with repeats: $repeatCount / $($total-1) ($([math]::Round($repeatCount/($total-1)*100,1))%)"
Write-Output "  Position repeats: bai=$($repeatPos[0]) shi=$($repeatPos[1]) ge=$($repeatPos[2])"
Write-Output ""

# === 6. 012 ROAD PATTERNS ===
Write-Output "===== 6. 012 ROAD PATTERNS ====="
$roadFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $r0 = ($data[$i].n | Where-Object { $_ % 3 -eq 0 }).Count
    $r1 = ($data[$i].n | Where-Object { $_ % 3 -eq 1 }).Count
    $r2 = ($data[$i].n | Where-Object { $_ % 3 -eq 2 }).Count
    $key = "${r0}-${r1}-${r2}"
    if (-not $roadFreq.ContainsKey($key)) { $roadFreq[$key] = 0 }
    $roadFreq[$key]++
}
$topRoad = $roadFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8
foreach ($r in $topRoad) {
    $pct = [math]::Round($r.Value / $total * 100, 1)
    Write-Output "  $($r.Key): $($r.Value)x ($pct%)"
}
Write-Output ""

# === 7. CONSECUTIVE/ADJACENT PATTERNS ===
Write-Output "===== 7. CONSECUTIVE PATTERNS ====="
$consCount = 0
for ($i = 0; $i -lt $total; $i++) {
    $sorted = $data[$i].n | Sort-Object
    if (($sorted[1] - $sorted[0] -eq 1 -and $sorted[2] - $sorted[1] -eq 1) -or
        ($sorted[0] -eq 0 -and $sorted[1] -eq 8 -and $sorted[2] -eq 9) -or
        ($sorted[0] -eq 0 -and $sorted[1] -eq 1 -and $sorted[2] -eq 9)) {
        $consCount++
    }
}
Write-Output "  Consecutive numbers: $consCount / $total ($([math]::Round($consCount/$total*100,1))%)"

# Adjacent pairs (差值为1)
$adjCount = 0
for ($i = 0; $i -lt $total; $i++) {
    $sorted = $data[$i].n | Sort-Object
    if ($sorted[1] - $sorted[0] -eq 1 -or $sorted[2] - $sorted[1] -eq 1) {
        $adjCount++
    }
}
Write-Output "  Adjacent pairs: $adjCount / $total ($([math]::Round($adjCount/$total*100,1))%)"
Write-Output ""

# === 8. MISSING VALUES (遗漏值) ===
Write-Output "===== 8. MISSING VALUES ====="
$posNames = @("bai","shi","ge")
for ($pos = 0; $pos -lt 3; $pos++) {
    $lastSeen = @{}
    for ($d = 0; $d -le 9; $d++) { $lastSeen[$d] = -1 }
    for ($i = 0; $i -lt $total; $i++) {
        $lastSeen[$data[$i].n[$pos]] = $i
    }
    $missing = @()
    for ($d = 0; $d -le 9; $d++) {
        $age = if ($lastSeen[$d] -ge 0) { $total - 1 - $lastSeen[$d] } else { $total }
        $missing += "$d=$age"
    }
    Write-Output "  $($posNames[$pos]): $($missing -join ', ')"
}
Write-Output ""

# === 9. HOT/COLD NUMBERS ===
Write-Output "===== 9. HOT/COLD NUMBERS ====="
# Last 30 periods
$last30 = $data[($total-30)..($total-1)]
$freq30 = @{}
for ($d = 0; $d -le 9; $d++) { $freq30[$d] = 0 }
foreach ($item in $last30) {
    foreach ($n in $item.n) { $freq30[$n]++ }
}
Write-Output "Last 30 periods frequency:"
$hot = $freq30.GetEnumerator() | Sort-Object Value -Descending
$hotStr = ($hot | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
Write-Output "  $hotStr"
Write-Output ""

# === 10. POSITION-SPECIFIC PATTERNS ===
Write-Output "===== 10. POSITION PATTERNS ====="
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $freq = @{}
    for ($d = 0; $d -le 9; $d++) { $freq[$d] = 0 }
    for ($i = 0; $i -lt $total; $i++) { $freq[$data[$i].n[$pos]]++ }
    
    $top3 = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $bot3 = $freq.GetEnumerator() | Sort-Object Value | Select-Object -First 3
    
    Write-Output "  $pn TOP3: $(($top3 | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ', ')"
    Write-Output "  $pn BOT3: $(($bot3 | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ', ')"
}
Write-Output ""

# === 11. TRANSITION MATRIX ===
Write-Output "===== 11. TRANSITION PATTERNS ====="
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "  $pn transitions:"
    
    $trans = @{}
    for ($i = 0; $i -lt $total - 1; $i++) {
        $cur = $data[$i].n[$pos]
        $next = $data[$i+1].n[$pos]
        $key = "$cur->$next"
        if (-not $trans.ContainsKey($key)) { $trans[$key] = 0 }
        $trans[$key]++
    }
    
    $topTrans = $trans.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    foreach ($t in $topTrans) {
        $pct = [math]::Round($t.Value / ($total-1) * 100, 1)
        Write-Output "    $($t.Key): $($t.Value)x ($pct%)"
    }
    Write-Output ""
}
