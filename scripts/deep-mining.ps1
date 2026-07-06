# 深度规律挖掘 - 凉夏进化版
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

Write-Output "=== Deep Pattern Mining ==="
Write-Output "Data: $total periods"
Write-Output ""

# === 1. DIGIT PAIR ANALYSIS ===
Write-Output "===== 1. DIGIT PAIR ANALYSIS ====="
# When two specific digits appear together, what happens next?
$pairNext = @{}
for ($i = 0; $i -lt $total - 1; $i++) {
    $sorted = $data[$i].n | Sort-Object
    $pairKey = "$($sorted[0])$($sorted[1])$($sorted[2])"
    if (-not $pairNext.ContainsKey($pairKey)) { $pairNext[$pairKey] = @() }
    $next = $data[$i+1].n -join ''
    $pairNext[$pairKey] += $next
}

# Find pairs that appear at least 3 times
$commonPairs = $pairNext.GetEnumerator() | Where-Object { $_.Value.Count -ge 3 } | Sort-Object { $_.Value.Count } -Descending | Select-Object -First 10
Write-Output "Common digit combinations (appear 3+ times):"
foreach ($p in $commonPairs) {
    $freq = @{}
    foreach ($n in $p.Value) { if (-not $freq.ContainsKey($n)) { $freq[$n] = 0 }; $freq[$n]++ }
    $topNext = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $nextStr = ($topNext | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output "  $($p.Key) -> $nextStr (total=$($p.Value.Count))"
}
Write-Output ""

# === 2. SUM PATTERN ANALYSIS ===
Write-Output "===== 2. SUM PATTERN ANALYSIS ====="
# When sum is X, what sum appears next?
$sumNext = @{}
for ($i = 0; $i -lt $total - 1; $i++) {
    $curSum = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    $nextSum = $data[$i+1].n[0] + $data[$i+1].n[1] + $data[$i+1].n[2]
    if (-not $sumNext.ContainsKey($curSum)) { $sumNext[$curSum] = @() }
    $sumNext[$curSum] += $nextSum
}

# Find sum patterns
$sumPatterns = $sumNext.GetEnumerator() | Where-Object { $_.Value.Count -ge 5 } | Sort-Object { $_.Value.Count } -Descending | Select-Object -First 8
Write-Output "Sum transition patterns (5+ occurrences):"
foreach ($s in $sumPatterns) {
    $freq = @{}
    foreach ($n in $s.Value) { if (-not $freq.ContainsKey($n)) { $freq[$n] = 0 }; $freq[$n]++ }
    $topNext = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $nextStr = ($topNext | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output "  Sum$($s.Key) -> $nextStr (total=$($s.Value.Count))"
}
Write-Output ""

# === 3. SPAN PATTERN ANALYSIS ===
Write-Output "===== 3. SPAN PATTERN ANALYSIS ====="
$spanNext = @{}
for ($i = 0; $i -lt $total - 1; $i++) {
    $curSpan = ($data[$i].n | Measure-Object -Maximum).Maximum - ($data[$i].n | Measure-Object -Minimum).Minimum
    $nextSpan = ($data[$i+1].n | Measure-Object -Maximum).Maximum - ($data[$i+1].n | Measure-Object -Minimum).Minimum
    if (-not $spanNext.ContainsKey($curSpan)) { $spanNext[$curSpan] = @() }
    $spanNext[$curSpan] += $nextSpan
}

$spanPatterns = $spanNext.GetEnumerator() | Where-Object { $_.Value.Count -ge 8 } | Sort-Object { $_.Value.Count } -Descending | Select-Object -First 6
Write-Output "Span transition patterns (8+ occurrences):"
foreach ($s in $spanPatterns) {
    $freq = @{}
    foreach ($n in $s.Value) { if (-not $freq.ContainsKey($n)) { $freq[$n] = 0 }; $freq[$n]++ }
    $topNext = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $nextStr = ($topNext | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output "  Span$($s.Key) -> $nextStr (total=$($s.Value.Count))"
}
Write-Output ""

# === 4. POSITION GAP ANALYSIS ===
Write-Output "===== 4. POSITION GAP ANALYSIS ====="
# How many periods until a digit reappears at the same position?
$posNames = @("Bai","Shi","Ge")
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn gap distribution:"
    
    $gaps = @()
    for ($digit = 0; $digit -le 9; $digit++) {
        $lastSeen = -1
        for ($i = 0; $i -lt $total; $i++) {
            if ($data[$i].n[$pos] -eq $digit) {
                if ($lastSeen -ge 0) {
                    $gaps += ($i - $lastSeen)
                }
                $lastSeen = $i
            }
        }
    }
    
    $gapFreq = @{}
    foreach ($g in $gaps) {
        if (-not $gapFreq.ContainsKey($g)) { $gapFreq[$g] = 0 }
        $gapFreq[$g]++
    }
    $topGaps = $gapFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    $gapStr = ($topGaps | ForEach-Object { "gap$($_.Key):$($_.Value)" }) -join ", "
    Write-Output "  $gapStr"
}
Write-Output ""

# === 5. CONSECUTIVE PATTERN ===
Write-Output "===== 5. CONSECUTIVE PATTERN ====="
# When a number appears consecutively, what happens next?
$consecNext = @()
for ($i = 1; $i -lt $total - 1; $i++) {
    for ($pos = 0; $pos -lt 3; $pos++) {
        if ($data[$i].n[$pos] -eq $data[$i-1].n[$pos]) {
            $consecNext += @{
                pos = $pos
                digit = $data[$i].n[$pos]
                next_ = $data[$i+1].n[$pos]
            }
        }
    }
}

Write-Output "After consecutive repeat, next digit distribution:"
$consecFreq = @{}
foreach ($c in $consecNext) {
    $key = "$($c.digit)->$($c.next_)"
    if (-not $consecFreq.ContainsKey($key)) { $consecFreq[$key] = 0 }
    $consecFreq[$key]++
}
$topConsec = $consecFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
foreach ($c in $topConsec) {
    Write-Output "  $($c.Key): $($c.Value)x"
}
Write-Output ""

# === 6. HOT/COLD TRANSITION ===
Write-Output "===== 6. HOT/COLD TRANSITION ====="
# When a hot number (appears 2+ times in last 5 periods) appears, what happens next?
$hotNext = @()
for ($i = 5; $i -lt $total - 1; $i++) {
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digit = $data[$i].n[$pos]
        $count = 0
        for ($j = $i-4; $j -le $i; $j++) {
            if ($data[$j].n[$pos] -eq $digit) { $count++ }
        }
        if ($count -ge 2) {
            $hotNext += @{
                pos = $pos
                digit = $digit
                count = $count
                next_ = $data[$i+1].n[$pos]
            }
        }
    }
}

Write-Output "After hot number (2+ in 5 periods), next digit:"
$hotFreq = @{}
foreach ($h in $hotNext) {
    $key = "$($h.digit)(x$($h.count))->$($h.next_)"
    if (-not $hotFreq.ContainsKey($key)) { $hotFreq[$key] = 0 }
    $hotFreq[$key]++
}
$topHot = $hotFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
foreach ($h in $topHot) {
    Write-Output "  $($h.Key): $($h.Value)x"
}
Write-Output ""

# === 7. COLD NUMBER COMEBACK ===
Write-Output "===== 7. COLD NUMBER COMEBACK ====="
# When a cold number (hasn't appeared for 10+ periods) appears, what happens next?
$coldNext = @()
for ($i = 10; $i -lt $total - 1; $i++) {
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digit = $data[$i].n[$pos]
        $lastSeen = -1
        for ($j = $i-1; $j -ge [math]::Max(0, $i-20); $j--) {
            if ($data[$j].n[$pos] -eq $digit) { $lastSeen = $j; break }
        }
        $gap = if ($lastSeen -ge 0) { $i - $lastSeen } else { 20 }
        if ($gap -ge 10) {
            $coldNext += @{
                pos = $pos
                digit = $digit
                gap = $gap
                next_ = $data[$i+1].n[$pos]
            }
        }
    }
}

Write-Output "After cold number comeback (10+ gap), next digit:"
$coldFreq = @{}
foreach ($c in $coldNext) {
    $key = "$($c.digit)(gap$($c.gap))->$($c.next_)"
    if (-not $coldFreq.ContainsKey($key)) { $coldFreq[$key] = 0 }
    $coldFreq[$key]++
}
$topCold = $coldFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
foreach ($c in $topCold) {
    Write-Output "  $($c.Key): $($c.Value)x"
}
Write-Output ""

# === 8. BACKTEST IMPROVED MODEL ===
Write-Output "===== 8. BACKTEST IMPROVED MODEL ====="
# Test the improved voting system on historical data
$correct = 0
$totalTests = 0

for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Simple prediction: use most common transition
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digit = $lastHist.n[$pos]
        $distSeq = @()
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $distSeq += ($hist[$i+1].n[$pos] - $digit)
            }
        }
        
        if ($distSeq.Count -ge 3) {
            $totalTests++
            $freq = @{}
            foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
            $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $predNum = $digit + $top.Key
            if ($predNum -ge 0 -and $predNum -le 9 -and $predNum -eq $actual.n[$pos]) {
                $correct++
            }
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
