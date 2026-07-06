param()

$json = Get-Content 'D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json' -Raw -Encoding UTF8 | ConvertFrom-Json
$total = $json.Count

Write-Output "=== OVERVIEW ==="
Write-Output "Total periods: $total"
Write-Output "Range: $($json[0].period) to $($json[-1].period)"

$recent = $json[-50..-1]
Write-Output ""
Write-Output "=== RECENT 50 PERIODS ANALYSIS ==="

# Frequency
$pos0 = @(0)*10
$pos1 = @(0)*10
$pos2 = @(0)*10
foreach ($item in $recent) {
    $pos0[[int]$item.nums[0]]++
    $pos1[[int]$item.nums[1]]++
    $pos2[[int]$item.nums[2]]++
}

Write-Output ""
Write-Output "--- Frequency (bai/shi/ge) ---"
$bStr = ""; for($i=0;$i-le 9;$i++){$bStr += "$i=$($pos0[$i]) "}
Write-Output "Bai: $bStr"
$sStr = ""; for($i=0;$i-le 9;$i++){$sStr += "$i=$($pos1[$i]) "}
Write-Output "Shi: $sStr"
$gStr = ""; for($i=0;$i-le 9;$i++){$gStr += "$i=$($pos2[$i]) "}
Write-Output "Ge: $gStr"

# Odd/Even
$oddCount = 0; $evenCount = 0
foreach ($item in $recent) {
    foreach ($n in $item.nums) { if ($n % 2 -eq 1) { $oddCount++ } else { $evenCount++ } }
}
Write-Output ""
Write-Output "--- Odd/Even ---"
Write-Output "Odd: $oddCount  Even: $evenCount"

# Big/Small
$bigCount = 0; $smallCount = 0
foreach ($item in $recent) {
    foreach ($n in $item.nums) { if ($n -ge 5) { $bigCount++ } else { $smallCount++ } }
}
Write-Output ""
Write-Output "--- Big/Small ---"
Write-Output "Big(5-9): $bigCount  Small(0-4): $smallCount"

# Sum
$sums = @()
foreach ($item in $recent) { $sums += ($item.nums[0] + $item.nums[1] + $item.nums[2]) }
$sumStats = $sums | Measure-Object -Average -Minimum -Maximum
Write-Output ""
Write-Output "--- Sum ---"
Write-Output "Min: $($sumStats.Minimum)  Max: $($sumStats.Maximum)  Avg: $([math]::Round($sumStats.Average,1))"

# Sum freq top5
$sumDist = @{}
foreach ($s in $sums) { if ($sumDist.ContainsKey($s)) { $sumDist[$s]++ } else { $sumDist[$s] = 1 } }
$topSums = $sumDist.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
$tsStr = ""
foreach ($t in $topSums) { $tsStr += "$($t.Name)($($t.Value)x) " }
Write-Output "Top sums: $tsStr"

# Span
$spans = @()
foreach ($item in $recent) {
    $sorted = $item.nums | Sort-Object
    $spans += ($sorted[2] - $sorted[0])
}
Write-Output ""
Write-Output "--- Span ---"
$spanDist = @{}
foreach ($sp in $spans) { if ($spanDist.ContainsKey($sp)) { $spanDist[$sp]++ } else { $spanDist[$sp] = 1 } }
$topSpans = $spanDist.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
$spStr = ""
foreach ($t in $topSpans) { $spStr += "$($t.Name)($($t.Value)x) " }
Write-Output "Top spans: $spStr"

# Missing
Write-Output ""
Write-Output "--- Missing (periods since last seen) ---"
$lastSeen = @{}
for ($i=0; $i -le 9; $i++) { $lastSeen[$i] = -1 }
for ($i=$recent.Count-1; $i -ge 0; $i--) {
    foreach ($n in $recent[$i].nums) {
        $nInt = [int]$n
        if ($lastSeen[$nInt] -eq -1) { $lastSeen[$nInt] = ($recent.Count - 1 - $i) }
    }
}
$missStr = ""
for ($i=0; $i -le 9; $i++) { $missStr += "$i=$($lastSeen[$i]) " }
Write-Output "Missing: $missStr"

# 012 Road
Write-Output ""
Write-Output "--- 012 Road ---"
$road0 = 0; $road1 = 0; $road2 = 0
foreach ($item in $recent) {
    foreach ($n in $item.nums) {
        $r = $n % 3
        if ($r -eq 0) { $road0++ }
        elseif ($r -eq 1) { $road1++ }
        else { $road2++ }
    }
}
Write-Output "Road0: $road0  Road1: $road1  Road2: $road2"

# Last 10
Write-Output ""
Write-Output "--- Last 10 Draws ---"
$last10 = $json[-10..-1]
foreach ($item in $last10) {
    $sum = $item.nums[0] + $item.nums[1] + $item.nums[2]
    $oe = ""
    $bs = ""
    foreach ($n in $item.nums) {
        if ($n % 2 -eq 1) { $oe += "O" } else { $oe += "E" }
        if ($n -ge 5) { $bs += "B" } else { $bs += "S" }
    }
    Write-Output "$($item.period): $($item.nums[0])$($item.nums[1])$($item.nums[2])  sum=$sum  $oe  $bs"
}

# Last 5 trend
Write-Output ""
Write-Output "--- Last 5 Trend ---"
$last5 = $json[-5..-1]
$numsStr = ($last5 | ForEach-Object { "$($_.nums[0])$($_.nums[1])$($_.nums[2])" }) -join " -> "
$sumStr = ($last5 | ForEach-Object { $_.nums[0]+$_.nums[1]+$_.nums[2] }) -join " -> "
Write-Output "Numbers: $numsStr"
Write-Output "Sums: $sumStr"
