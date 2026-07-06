# 关联模式分析 - 凉夏进化版27.0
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

Write-Output "=== RELATIONSHIP PATTERN ANALYSIS ==="
Write-Output ""

# 1. Cross-position correlation
Write-Output "===== 1. CROSS-POSITION CORRELATION ====="

$baiToShi = @{}
$baiToGe = @{}
$shiToGe = @{}

for ($i = 1; $i -lt $total; $i++) {
    $bai = $data[$i-1].n[0]
    $shi = $data[$i].n[1]
    $ge = $data[$i].n[2]
    
    $key1 = "$bai->$shi"
    $key2 = "$bai->$ge"
    $key3 = "$shi->$ge"
    
    if (-not $baiToShi.ContainsKey($key1)) { $baiToShi[$key1] = 0 }
    if (-not $baiToGe.ContainsKey($key2)) { $baiToGe[$key2] = 0 }
    if (-not $shiToGe.ContainsKey($key3)) { $shiToGe[$key3] = 0 }
    
    $baiToShi[$key1]++
    $baiToGe[$key2]++
    $shiToGe[$key3]++
}

Write-Output "Bai->Shi top patterns:"
$baiToShi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}

Write-Output ""
Write-Output "Bai->Ge top patterns:"
$baiToGe.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}

Write-Output ""
Write-Output "Shi->Ge top patterns:"
$shiToGe.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}
Write-Output ""

# 2. Period-to-period correlation
Write-Output "===== 2. PERIOD-TO-PERIOD CORRELATION ====="

$periodToPeriod = @{}

for ($i = 0; $i -lt $total - 1; $i++) {
    $curr = "$($data[$i].n[0])$($data[$i].n[1])$($data[$i].n[2])"
    $next = "$($data[$i+1].n[0])$($data[$i+1].n[1])$($data[$i+1].n[2])"
    
    $key = "$curr->$next"
    if (-not $periodToPeriod.ContainsKey($key)) { $periodToPeriod[$key] = 0 }
    $periodToPeriod[$key]++
}

Write-Output "Period-to-period top patterns:"
$periodToPeriod.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 15 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}
Write-Output ""

# 3. Sum and span patterns
Write-Output "===== 3. SUM AND SPAN PATTERNS ====="

$sumToNext = @{}
$spanToNext = @{}

for ($i = 0; $i -lt $total - 1; $i++) {
    $sum = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    $span = ($data[$i].n | Measure-Object -Maximum).Maximum - ($data[$i].n | Measure-Object -Minimum).Minimum
    
    $nextSum = $data[$i+1].n[0] + $data[$i+1].n[1] + $data[$i+1].n[2]
    $nextSpan = ($data[$i+1].n | Measure-Object -Maximum).Maximum - ($data[$i+1].n | Measure-Object -Minimum).Minimum
    
    $sumKey = "$sum->$nextSum"
    $spanKey = "$span->$nextSpan"
    
    if (-not $sumToNext.ContainsKey($sumKey)) { $sumToNext[$sumKey] = 0 }
    if (-not $spanToNext.ContainsKey($spanKey)) { $spanToNext[$spanKey] = 0 }
    
    $sumToNext[$sumKey]++
    $spanToNext[$spanKey]++
}

Write-Output "Sum->nextSum top patterns:"
$sumToNext.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}

Write-Output ""
Write-Output "Span->nextSpan top patterns:"
$spanToNext.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}
Write-Output ""

# 4. Odd/even patterns
Write-Output "===== 4. ODD/EVEN PATTERNS ====="

$oddEvenToNext = @{}

for ($i = 0; $i -lt $total - 1; $i++) {
    $oe = ""
    for ($j = 0; $j -lt 3; $j++) {
        $oe += if ($data[$i].n[$j] % 2 -eq 0) { "E" } else { "O" }
    }
    
    $nextOe = ""
    for ($j = 0; $j -lt 3; $j++) {
        $nextOe += if ($data[$i+1].n[$j] % 2 -eq 0) { "E" } else { "O" }
    }
    
    $key = "$oe->$nextOe"
    if (-not $oddEvenToNext.ContainsKey($key)) { $oddEvenToNext[$key] = 0 }
    $oddEvenToNext[$key]++
}

Write-Output "Odd/Even->nextOdd/Even top patterns:"
$oddEvenToNext.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}
Write-Output ""

# 5. Big/small patterns
Write-Output "===== 5. BIG/SMALL PATTERNS ====="

$bigSmallToNext = @{}

for ($i = 0; $i -lt $total - 1; $i++) {
    $bs = ""
    for ($j = 0; $j -lt 3; $j++) {
        $bs += if ($data[$i].n[$j] -ge 5) { "B" } else { "S" }
    }
    
    $nextBs = ""
    for ($j = 0; $j -lt 3; $j++) {
        $nextBs += if ($data[$i+1].n[$j] -ge 5) { "B" } else { "S" }
    }
    
    $key = "$bs->$nextBs"
    if (-not $bigSmallToNext.ContainsKey($key)) { $bigSmallToNext[$key] = 0 }
    $bigSmallToNext[$key]++
}

Write-Output "Big/Small->nextBig/Small top patterns:"
$bigSmallToNext.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)"
}
Write-Output ""

# 6. Apply cross-position patterns to prediction
Write-Output "===== 6. CROSS-POSITION PREDICTION ====="

$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

# Predict Shi based on Bai
$bai = $last.n[0]
$baiShiFreq = @{}
for ($d = 0; $d -le 9; $d++) { $baiShiFreq[$d] = 0 }

foreach ($key in $baiToShi.Keys) {
    if ($key -match "^$bai->(\d)$") {
        $baiShiFreq[[int]$matches[1]] += $baiToShi[$key]
    }
}

Write-Output ""
Write-Output "Shi prediction based on Bai=$bai :"
$sorted = $baiShiFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
Write-Output "  $topStr"

# Predict Ge based on Bai
$baiGeFreq = @{}
for ($d = 0; $d -le 9; $d++) { $baiGeFreq[$d] = 0 }

foreach ($key in $baiToGe.Keys) {
    if ($key -match "^$bai->(\d)$") {
        $baiGeFreq[[int]$matches[1]] += $baiToGe[$key]
    }
}

Write-Output "Ge prediction based on Bai=$bai :"
$sorted = $baiGeFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
Write-Output "  $topStr"

# Predict Ge based on Shi
$shi = $last.n[1]
$shiGeFreq = @{}
for ($d = 0; $d -le 9; $d++) { $shiGeFreq[$d] = 0 }

foreach ($key in $shiToGe.Keys) {
    if ($key -match "^$shi->(\d)$") {
        $shiGeFreq[[int]$matches[1]] += $shiToGe[$key]
    }
}

Write-Output "Ge prediction based on Shi=$shi :"
$sorted = $shiGeFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
Write-Output "  $topStr"
Write-Output ""

# 7. Sum and span prediction
Write-Output "===== 7. SUM AND SPAN PREDICTION ====="

$currentSum = $last.n[0] + $last.n[1] + $last.n[2]
$currentSpan = ($last.n | Measure-Object -Maximum).Maximum - ($last.n | Measure-Object -Minimum).Minimum

$sumFreq = @{}
for ($d = 0; $d -le 27; $d++) { $sumFreq[$d] = 0 }

foreach ($key in $sumToNext.Keys) {
    if ($key -match "^$currentSum->(\d+)$") {
        $sumFreq[[int]$matches[1]] += $sumToNext[$key]
    }
}

Write-Output "Sum prediction (current=$currentSum):"
$sorted = $sumFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
Write-Output "  $topStr"

$spanFreq = @{}
for ($d = 0; $d -le 9; $d++) { $spanFreq[$d] = 0 }

foreach ($key in $spanToNext.Keys) {
    if ($key -match "^$currentSpan->(\d+)$") {
        $spanFreq[[int]$matches[1]] += $spanToNext[$key]
    }
}

Write-Output "Span prediction (current=$currentSpan):"
$sorted = $spanFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$topStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
Write-Output "  $topStr"
