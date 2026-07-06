# 多维度联合规律分析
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

# Calculate all metrics for each period
$metrics = @()
for ($i = 0; $i -lt $total; $i++) {
    $sum = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    $sumTail = $sum % 10
    $span = ($data[$i].n | Measure-Object -Maximum).Maximum - ($data[$i].n | Measure-Object -Minimum).Minimum
    $odd = ($data[$i].n | Where-Object { $_ % 2 -eq 1 }).Count
    $big = ($data[$i].n | Where-Object { $_ -ge 5 }).Count
    
    $metrics += @{
        period = $data[$i].period
        nums = $data[$i].n
        sum = $sum
        sumTail = $sumTail
        span = $span
        odd = $odd
        even = 3 - $odd
        big = $big
        small = 3 - $big
    }
}

Write-Output "=== $($total) periods loaded ==="
Write-Output ""

# === 1. ODD/EVEN TRANSITION NARROW DISTANCE ===
Write-Output "===== 1. ODD/EVEN NARROW DISTANCE ====="
for ($target = 0; $target -le 3; $target++) {
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($metrics[$i].odd -eq $target) {
            $next_ = $metrics[$i+1].odd
            $distSeq += ($next_ - $target)
        }
    }
    
    if ($distSeq.Count -lt 3) { continue }
    
    Write-Output "odd=$target ($($distSeq.Count)次):"
    Write-Output "  dist: $($distSeq -join ',')"
    
    # Frequency
    $freq = @{}
    foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    Write-Output "  TOP: $(($top | ForEach-Object { "d$($_.Key)x$($_.Value)" }) -join ', ')"
    Write-Output ""
}

# === 2. BIG/SMALL TRANSITION NARROW DISTANCE ===
Write-Output "===== 2. BIG/SMALL NARROW DISTANCE ====="
for ($target = 0; $target -le 3; $target++) {
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($metrics[$i].big -eq $target) {
            $next_ = $metrics[$i+1].big
            $distSeq += ($next_ - $target)
        }
    }
    
    if ($distSeq.Count -lt 3) { continue }
    
    Write-Output "big=$target ($($distSeq.Count)次):"
    Write-Output "  dist: $($distSeq -join ',')"
    
    $freq = @{}
    foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    Write-Output "  TOP: $(($top | ForEach-Object { "d$($_.Key)x$($_.Value)" }) -join ', ')"
    Write-Output ""
}

# === 3. 012 ROAD TRANSITION ===
Write-Output "===== 3. 012 ROAD TRANSITION ====="
$roadData = @()
for ($i = 0; $i -lt $total; $i++) {
    $r0 = ($data[$i].n | Where-Object { $_ % 3 -eq 0 }).Count
    $r1 = ($data[$i].n | Where-Object { $_ % 3 -eq 1 }).Count
    $r2 = ($data[$i].n | Where-Object { $_ % 3 -eq 2 }).Count
    $roadData += "$r0-$r1-$r2"
}

$roadTrans = @{}
for ($i = 0; $i -lt $total - 1; $i++) {
    $key = "$($roadData[$i])->$($roadData[$i+1])"
    if (-not $roadTrans.ContainsKey($key)) { $roadTrans[$key] = 0 }
    $roadTrans[$key]++
}

$topRoad = $roadTrans.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
Write-Output "012 Road transitions (TOP 10):"
foreach ($t in $topRoad) {
    $pct = [math]::Round($t.Value / ($total-1) * 100, 1)
    Write-Output "  $($t.Key): $($t.Value)x ($pct%)"
}
Write-Output ""

# === 4. REPEAT PROBABILITY BY POSITION ===
Write-Output "===== 4. REPEAT PROBABILITY ====="
$posNames = @("bai","shi","ge")
for ($pos = 0; $pos -lt 3; $pos++) {
    $repeat = 0
    $totalPairs = $total - 1
    for ($i = 0; $i -lt $totalPairs; $i++) {
        if ($data[$i].n[$pos] -eq $data[$i+1].n[$pos]) { $repeat++ }
    }
    $rate = [math]::Round($repeat / $totalPairs * 100, 1)
    Write-Output "  $($posNames[$pos]) repeat: $repeat / $totalPairs = $rate%"
}
Write-Output ""

# === 5. CONSECUTIVE NUMBER PROBABILITY ===
Write-Output "===== 5. CONSECUTIVE PATTERNS ====="
$consCount = 0
$adjCount = 0
for ($i = 0; $i -lt $total; $i++) {
    $sorted = $data[$i].n | Sort-Object
    if ($sorted[1] - $sorted[0] -eq 1 -and $sorted[2] - $sorted[1] -eq 1) { $consCount++ }
    if ($sorted[1] - $sorted[0] -eq 1 -or $sorted[2] - $sorted[1] -eq 1) { $adjCount++ }
}
Write-Output "  Consecutive: $consCount / $total = $([math]::Round($consCount/$total*100,1))%"
Write-Output "  Adjacent pair: $adjCount / $total = $([math]::Round($adjCount/$total*100,1))%"
Write-Output ""

# === 6. HOT NUMBER CONTINUATION ===
Write-Output "===== 6. HOT NUMBER CONTINUATION ====="
# When a number appears in last period, how often does it appear again?
$hotCont = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $cont = 0
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $data[$i+1].n[$pos]) { $cont++ }
    }
    $hotCont[$posNames[$pos]] = [math]::Round($cont / ($total-1) * 100, 1)
}
Write-Output "  Position repeat rate: bai=$($hotCont['bai'])% shi=$($hotCont['shi'])% ge=$($hotCont['ge'])%"
Write-Output ""

# === 7. COLD NUMBER COMEBACK ===
Write-Output "===== 7. COLD NUMBER COMEBACK ====="
# When a number hasn't appeared for N periods, how often does it appear next?
for ($threshold = 5; $threshold -le 15; $threshold += 5) {
    $coldHits = 0
    $coldTotal = 0
    for ($pos = 0; $pos -lt 3; $pos++) {
        $lastSeen = @{}
        for ($d = 0; $d -le 9; $d++) { $lastSeen[$d] = -1 }
        for ($i = 0; $i -lt $total; $i++) {
            $digit = $data[$i].n[$pos]
            $age = if ($lastSeen[$digit] -ge 0) { $i - $lastSeen[$digit] } else { $total }
            if ($age -ge $threshold -and $i -gt 0) {
                $coldTotal++
                if ($digit -eq $data[$i].n[$pos]) { $coldHits++ }
            }
            $lastSeen[$digit] = $i
        }
    }
    if ($coldTotal -gt 0) {
        $rate = [math]::Round($coldHits / $coldTotal * 100, 1)
        Write-Output "  Cold (>= $threshold periods): $coldHits / $coldTotal = $rate%"
    }
}
Write-Output ""

# === 8. MULTI-DIMENSIONAL PATTERN ===
Write-Output "===== 8. MULTI-DIMENSIONAL PATTERN ====="
# When sumTail=X and span=Y and odd=Z, what happens next?
$multiPattern = @{}
for ($i = 0; $i -lt $total - 1; $i++) {
    $key = "$($metrics[$i].sumTail)-$($metrics[$i].span)-$($metrics[$i].odd)"
    if (-not $multiPattern.ContainsKey($key)) { $multiPattern[$key] = @() }
    $next = $metrics[$i+1]
    $multiPattern[$key] += "$($next.sumTail)-$($next.span)-$($next.odd)"
}

# Find most common patterns
$topMulti = $multiPattern.GetEnumerator() | Where-Object { $_.Value.Count -ge 3 } | Sort-Object { $_.Value.Count } -Descending | Select-Object -First 10
Write-Output "Common patterns (sumTail-span-odd):"
foreach ($m in $topMulti) {
    $freq = @{}
    foreach ($n in $m.Value) { if (-not $freq.ContainsKey($n)) { $freq[$n] = 0 }; $freq[$n]++ }
    $topNext = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $nextStr = ($topNext | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output "  $($m.Key) -> $nextStr (total=$($m.Value.Count))"
}
Write-Output ""

# === 9. POSITION-SPECIFIC NARROW DISTANCE WITH ALL METRICS ===
Write-Output "===== 9. COMPREHENSIVE POSITION ANALYSIS ====="
$last = $metrics[$total-1]
Write-Output "Current: $($last.period) = $($last.nums[0]) $($last.nums[1]) $($last.nums[2])"
Write-Output "Sum=$($last.sum) Tail=$($last.sumTail) Span=$($last.span) Odd=$($last.odd) Big=$($last.big)"
Write-Output ""

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.nums[$pos]
    
    # Get all distance sequences for this digit at this position
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $distSeq += ($data[$i+1].n[$pos] - $digit)
        }
    }
    
    if ($distSeq.Count -lt 2) { continue }
    
    Write-Output "$pn=$digit ($($distSeq.Count) occurrences):"
    Write-Output "  dist: $($distSeq -join ',')"
    
    # Frequency
    $freq = @{}
    foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    
    Write-Output "  TOP distances:"
    foreach ($t in $top) {
        $pct = [math]::Round($t.Value / $distSeq.Count * 100, 1)
        $nextNum = $digit + $t.Key
        if ($nextNum -ge 0 -and $nextNum -le 9) {
            Write-Output "    dist=$($t.Key) ($($t.Value)x, $pct%) => predict=$nextNum"
        }
    }
    Write-Output ""
}

# === 10. FINAL COMBINED PREDICTION ===
Write-Output "===== 10. FINAL PREDICTION ====="
Write-Output "Based on all patterns:"
Write-Output ""

# Collect all predictions
$predictions = @{}

# Position predictions
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.nums[$pos]
    
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $distSeq += ($data[$i+1].n[$pos] - $digit)
        }
    }
    
    if ($distSeq.Count -lt 2) { continue }
    
    $freq = @{}
    foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    
    foreach ($t in $top) {
        $nextNum = $digit + $t.Key
        if ($nextNum -ge 0 -and $nextNum -le 9) {
            $key = "$pn=$nextNum"
            $predictions[$key] = $t.Value
        }
    }
}

# Sum tail predictions
$stDist = @()
for ($i = 0; $i -lt $total - 1; $i++) {
    if ($metrics[$i].sumTail -eq $last.sumTail) {
        $stDist += ($metrics[$i+1].sumTail - $last.sumTail)
    }
}
if ($stDist.Count -ge 2) {
    $freq = @{}
    foreach ($d in $stDist) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 2
    foreach ($t in $top) {
        $nextNum = ($last.sumTail + $t.Key) % 10
        if ($nextNum -lt 0) { $nextNum += 10 }
        $predictions["tail=$nextNum"] = $t.Value
    }
}

# Span predictions
$spDist = @()
for ($i = 0; $i -lt $total - 1; $i++) {
    if ($metrics[$i].span -eq $last.span) {
        $spDist += ($metrics[$i+1].span - $last.span)
    }
}
if ($spDist.Count -ge 2) {
    $freq = @{}
    foreach ($d in $spDist) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 2
    foreach ($t in $top) {
        $nextNum = $last.span + $t.Key
        if ($nextNum -ge 0 -and $nextNum -le 9) {
            $predictions["span=$nextNum"] = $t.Value
        }
    }
}

# Output predictions sorted by confidence
$sorted = $predictions.GetEnumerator() | Sort-Object Value -Descending
Write-Output "Predictions (sorted by frequency):"
foreach ($p in $sorted) {
    Write-Output "  $($p.Key): $($p.Value) votes"
}
