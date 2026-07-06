# FC3D Analysis Script
$ErrorActionPreference = "SilentlyContinue"
$csvPath = "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv"
$allLines = Get-Content $csvPath -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }
$total = $data.Count
$recent = $data | Select-Object -Last 50

Write-Output "=== FC3D Analysis (Latest: $($data[$total-1].period)) ==="
Write-Output "Total periods: $total"
Write-Output ""

# === Number Frequency (50 periods) ===
$freq50 = @{}
for ($d = 0; $d -le 9; $d++) { $freq50[$d] = 0 }
foreach ($r in $recent) { foreach ($nn in $r.n) { $freq50[$nn]++ } }
$freqSorted = $freq50.GetEnumerator() | Sort-Object Value -Descending
Write-Output "=== Number Frequency (50 periods, total $($recent.Count * 3) digits) ==="
Write-Output "  Hot:  $(($freqSorted | Select-Object -First 5 | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ' ')"
Write-Output "  Cold: $(($freqSorted | Select-Object -Last 5 | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ' ')"

# === Position Frequency ===
Write-Output ""
Write-Output "=== Position Frequency (50 periods) ==="
foreach ($pos in 0..2) {
    $pf = @{}; for ($d = 0; $d -le 9; $d++) { $pf[$d] = 0 }
    foreach ($r in $recent) { $pf[$r.n[$pos]]++ }
    $pfSorted = $pf.GetEnumerator() | Sort-Object Value -Descending
    $posName = @("百位","十位","个位")[$pos]
    $topStr = ($pfSorted | Select-Object -First 3 | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ' '
    Write-Output "  ${posName}: $topStr"
}

# === Odd/Even ===
Write-Output ""
Write-Output "=== Odd/Even (50 periods) ==="
$oddTotal = 0; $evenTotal = 0
foreach ($r in $recent) { foreach ($nn in $r.n) { if ($nn % 2 -eq 1) { $oddTotal++ } else { $evenTotal++ } } }
Write-Output "  Odd:$oddTotal Even:$evenTotal = $oddTotal`:$evenTotal"

# Recent 10 odd/even pattern
$oePattern = @()
foreach ($r in ($data | Select-Object -Last 10)) {
    $oc = ($r.n | Where-Object { $_ % 2 -eq 1 }).Count
    $ec = 3 - $oc
    $oePattern += "${oc}:${ec}"
}
Write-Output "  Recent 10: $($oePattern -join ' ')"

# === Big/Small ===
Write-Output ""
Write-Output "=== Big/Small (50 periods) ==="
$bigTotal = 0; $smallTotal = 0
foreach ($r in $recent) { foreach ($nn in $r.n) { if ($nn -ge 5) { $bigTotal++ } else { $smallTotal++ } } }
Write-Output "  Big(>=5):$bigTotal Small(<5):$smallTotal = $bigTotal`:$smallTotal"

# === Sum ===
Write-Output ""
Write-Output "=== Sum Stats (50 periods) ==="
$sums = @()
foreach ($r in $recent) { $sums += ($r.n[0] + $r.n[1] + $r.n[2]) }
$avgSum = [math]::Round(($sums | Measure-Object -Average).Average, 1)
$minSum = ($sums | Measure-Object -Minimum).Minimum
$maxSum = ($sums | Measure-Object -Maximum).Maximum
Write-Output "  Avg:$avgSum Min:$minSum Max:$maxSum"
# Sum distribution
$sumDist = @{}
foreach ($s in $sums) { if (-not $sumDist.ContainsKey($s)) { $sumDist[$s] = 0 }; $sumDist[$s]++ }
$topSums = $sumDist.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
Write-Output "  Hot sums: $(($topSums | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ' ')"

# === Span ===
Write-Output ""
Write-Output "=== Span Stats (50 periods) ==="
$spans = @()
foreach ($r in $recent) { $spans += (($r.n | Measure-Object -Maximum).Maximum - ($r.n | Measure-Object -Minimum).Minimum) }
$avgSpan = [math]::Round(($spans | Measure-Object -Average).Average, 1)
$spanDist = @{}
foreach ($sp in $spans) { if (-not $spanDist.ContainsKey($sp)) { $spanDist[$sp] = 0 }; $spanDist[$sp]++ }
$topSpans = $spanDist.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
Write-Output "  Avg:$avgSpan  Hot: $(($topSpans | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ' ')"

# === 012 Route ===
Write-Output ""
Write-Output "=== 012 Road (50 periods) ==="
$r0 = 0; $r1 = 0; $r2 = 0
foreach ($r in $recent) { foreach ($nn in $r.n) { if ($nn % 3 -eq 0) { $r0++ } elseif ($nn % 3 -eq 1) { $r1++ } else { $r2++ } } }
Write-Output "  0-road:$r0 1-road:$r1 2-road:$r2 = $r0`:$r1`:$r2"

# Recent 10 012 patterns
$routePattern = @()
foreach ($r in ($data | Select-Object -Last 10)) {
    $c0 = ($r.n | Where-Object { $_ % 3 -eq 0 }).Count
    $c1 = ($r.n | Where-Object { $_ % 3 -eq 1 }).Count
    $c2 = 3 - $c0 - $c1
    $routePattern += "$c0`:$c1`:$c2"
}
Write-Output "  Recent 10: $($routePattern -join ' ')"

# === Miss Values ===
Write-Output ""
Write-Output "=== Current Miss Values ==="
$lastN = $data[$total - 1].n
foreach ($pos in 0..2) {
    $digit = $lastN[$pos]
    $miss = 0
    for ($i = $total - 2; $i -ge 0; $i--) {
        if ($data[$i].n[$pos] -ne $digit) { $miss++ } else { break }
    }
    $posName = @("百位","十位","个位")[$pos]
    Write-Output "  ${posName}: digit $digit, miss $miss periods"
}

# === Recent 10 Results ===
Write-Output ""
Write-Output "=== Recent 10 Draws ==="
foreach ($r in ($data | Select-Object -Last 10)) {
    $s = $r.n[0] + $r.n[1] + $r.n[2]
    $sp = ($r.n | Measure-Object -Maximum).Maximum - ($r.n | Measure-Object -Minimum).Minimum
    $oc = ($r.n | Where-Object { $_ % 2 -eq 1 }).Count
    $bc = ($r.n | Where-Object { $_ -ge 5 }).Count
    Write-Output "  $($r.period) = $($r.n[0])$($r.n[1])$($r.n[2])  sum=$s span=$sp odd=$oc big=$bc"
}

# === Consecutive/Repeat Patterns ===
Write-Output ""
Write-Output "=== Patterns ==="
$last = $data[$total - 1]
$prev = $data[$total - 2]
# Same digit repeats
$repeatCount = 0
for ($pos = 0; $pos -lt 3; $pos++) {
    if ($last.n[$pos] -eq $prev.n[$pos]) { $repeatCount++ }
}
Write-Output "  Last draw repeat digits (same position as prev): $repeatCount"

# Consecutive same sum range
$lastSum = $last.n[0] + $last.n[1] + $last.n[2]
$lastSpan = ($last.n | Measure-Object -Maximum).Maximum - ($last.n | Measure-Object -Minimum).Minimum
Write-Output "  Last draw: sum=$lastSum span=$lastSpan"
Write-Output "  Last draw type: $(if (($last.n | Sort-Object -Unique).Count -eq 3) { 'Zu6' } elseif (($last.n | Sort-Object -Unique).Count -eq 2) { 'Zu3' } else { 'BaoZi' })"

# Streak analysis
$streakSum = 0; $streakDir = $null
for ($i = $total - 1; $i -ge 1; $i--) {
    $cs = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    $ps = $data[$i-1].n[0] + $data[$i-1].n[1] + $data[$i-1].n[2]
    $dir = if ($cs -gt $ps) { "up" } elseif ($cs -lt $ps) { "down" } else { "flat" }
    if ($null -eq $streakDir) { $streakDir = $dir; $streakSum = 1 }
    elseif ($dir -eq $streakDir) { $streakSum++ } else { break }
}
Write-Output "  Sum trend streak: $streakDir for $streakSum draws"
