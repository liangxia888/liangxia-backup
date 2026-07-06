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
$last50 = $data[($total-50)..($total-1)]

Write-Output "=== Last 50 periods (2026105-2026154) ==="
Write-Output ""

# Sum stats
$sums = @()
foreach ($d in $last50) { $sums += ($d.n[0] + $d.n[1] + $d.n[2]) }
$avgSum = [math]::Round(($sums | Measure-Object -Average).Average, 1)
$minSum = ($sums | Measure-Object -Minimum).Minimum
$maxSum = ($sums | Measure-Object -Maximum).Maximum
Write-Output "Sum range: $minSum - $maxSum, Avg: $avgSum"

# Odd/Even
Write-Output ""
Write-Output "Odd/Even (last 50):"
$oeHash = @{}
foreach ($d in $last50) {
    $o = 0
    foreach ($v in $d.n) { if ($v % 2 -eq 1) { $o++ } }
    $e = 3 - $o
    $key = "${o}O${e}E"
    if (-not $oeHash.ContainsKey($key)) { $oeHash[$key] = 0 }
    $oeHash[$key]++
}
$oeHash.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)x"
}

# Big/Small
Write-Output ""
Write-Output "Big/Small (last 50):"
$bsHash = @{}
foreach ($d in $last50) {
    $b = 0
    foreach ($v in $d.n) { if ($v -ge 5) { $b++ } }
    $s = 3 - $b
    $key = "${b}B${s}S"
    if (-not $bsHash.ContainsKey($key)) { $bsHash[$key] = 0 }
    $bsHash[$key]++
}
$bsHash.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)x"
}

# 012 road
Write-Output ""
Write-Output "012-road (last 50 TOP5):"
$roadHash = @{}
foreach ($d in $last50) {
    $r0 = 0; $r1 = 0; $r2 = 0
    foreach ($v in $d.n) {
        $m = $v % 3
        if ($m -eq 0) { $r0++ }
        elseif ($m -eq 1) { $r1++ }
        else { $r2++ }
    }
    $key = "$r0-$r1-$r2"
    if (-not $roadHash.ContainsKey($key)) { $roadHash[$key] = 0 }
    $roadHash[$key]++
}
$roadHash.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5 | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)x"
}

# Last 10 draws
Write-Output ""
Write-Output "Last 10 draws:"
for ($i = $total - 10; $i -lt $total; $i++) {
    $d = $data[$i]
    $sum = $d.n[0] + $d.n[1] + $d.n[2]
    Write-Output "  $($d.period): $($d.n[0]) $($d.n[1]) $($d.n[2]) sum=$sum"
}

# Frequency per position last 50
Write-Output ""
Write-Output "Position freq (last 50):"
$pnames = @("Bai","Shi","Ge")
for ($pos = 0; $pos -lt 3; $pos++) {
    $freq = @{}
    for ($d = 0; $d -le 9; $d++) { $freq[$d] = 0 }
    foreach ($rec in $last50) { $freq[$rec.n[$pos]]++ }
    $top3 = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($top3 | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
    Write-Output "  $($pnames[$pos]): $topStr"
}

# Missing values
Write-Output ""
Write-Output "Current miss:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $pnames[$pos]
    $lastDigit = $last50[49].n[$pos]
    $miss = 0
    for ($i = 48; $i -ge 0; $i--) {
        if ($last50[$i].n[$pos] -eq $lastDigit) { break }
        $miss++
    }
    Write-Output "  $pn pos: last=$lastDigit miss=$miss"
}

# Hot numbers
Write-Output ""
Write-Output "Hot numbers (all pos, last 50):"
$allFreq = @{}
for ($d = 0; $d -le 9; $d++) { $allFreq[$d] = 0 }
foreach ($rec in $last50) {
    foreach ($v in $rec.n) { $allFreq[$v]++ }
}
$allFreq.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
    Write-Output "  $($_.Key): $($_.Value)x"
}
