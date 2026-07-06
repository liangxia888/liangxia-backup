chcp 65001 | Out-Null
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$data = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json" -Raw | ConvertFrom-Json
$all = $data | Sort-Object { [int]$_.period }
$latest = $all[-1]
$last50 = $all[-50..-1]

# Frequency analysis (last 50)
$freq = @{}
0..9 | ForEach-Object { $freq["$_"] = 0 }
foreach ($d in $last50) { foreach ($n in $d.nums) { $freq["$n"]++ } }

# Position frequency
$posFreq = @(@{}, @{}, @{})
0..9 | ForEach-Object { $posFreq[0]["$_"]=0; $posFreq[1]["$_"]=0; $posFreq[2]["$_"]=0 }
foreach ($d in $last50) { for ($i=0;$i -lt 3;$i++) { $posFreq[$i]["$($d.nums[$i])"]++ } }

# Odd/Even
$oddEven = @{"all_odd"=0;"two_odd"=0;"one_odd"=0;"all_even"=0}
foreach ($d in $last50) {
    $odd = 0; foreach ($n in $d.nums) { if ($n % 2 -eq 1) { $odd++ } }
    switch ($odd) {
        3 { $oddEven["all_odd"]++ }
        2 { $oddEven["two_odd"]++ }
        1 { $oddEven["one_odd"]++ }
        0 { $oddEven["all_even"]++ }
    }
}

# Big/Small
$bigSmall = @{"all_small"=0;"two_small"=0;"one_small"=0;"all_big"=0}
foreach ($d in $last50) {
    $big = 0; foreach ($n in $d.nums) { if ($n -ge 5) { $big++ } }
    switch ($big) {
        3 { $bigSmall["all_big"]++ }
        2 { $bigSmall["one_small"]++ }
        1 { $bigSmall["two_small"]++ }
        0 { $bigSmall["all_small"]++ }
    }
}

# Sum
$sums = @{}
foreach ($d in $last50) { $s = 0; foreach ($n in $d.nums) { $s += $n }; if (-not $sums["$s"]){$sums["$s"]=0}; $sums["$s"]++ }
$sumKeys = $sums.Keys | Sort-Object { [int]$_ }

# Span
$spans = @{}
foreach ($d in $last50) {
    $min = 9; $max = 0
    foreach ($n in $d.nums) { if ($n -lt $min) { $min = $n }; if ($n -gt $max) { $max = $n } }
    $sp = $max - $min
    if (-not $spans["$sp"]){$spans["$sp"]=0}; $spans["$sp"]++
}

# Missing
$missing = @{}
0..9 | ForEach-Object { $missing["$_"] = 0 }
$done = @{}
for ($i = $all.Count - 1; $i -ge 0; $i--) {
    foreach ($n in $all[$i].nums) {
        $ns = "$n"
        if (-not $done[$ns]) { $missing[$ns] = $all.Count - 1 - $i; $done[$ns] = $true }
    }
}

# 012 road
$road012 = @{"road0"=0;"road1"=0;"road2"=0}
foreach ($d in $last50) { foreach ($n in $d.nums) { $r = $n % 3; $road012["road$r"]++ } }

# Latest 10
$latest10 = $all[-10..-1]

# Hot/Cold
$sorted = $freq.GetEnumerator() | Sort-Object { [int]$_.Value } -Descending

Write-Output "=== FC3D Analysis Report ==="
Write-Output "Data: 2026001-2026151 ($($all.Count) periods) | Analysis: last 50 periods"
Write-Output ""
Write-Output "--- Latest Draw ---"
Write-Output "2026151: $($latest.nums[0]) $($latest.nums[1]) $($latest.nums[2])  Sum=$(( $latest.nums[0]+$latest.nums[1]+$latest.nums[2] ))"
Write-Output ""
Write-Output "--- Last 10 Draws ---"
foreach ($d in $latest10) {
    $s = 0; foreach ($n in $d.nums) { $s += $n }
    Write-Output "$($d.period): $($d.nums[0])$($d.nums[1])$($d.nums[2])  Sum=$s"
}
Write-Output ""
Write-Output "--- Number Frequency (last 50) ---"
0..9 | ForEach-Object {
    $t = $freq["$_"]; $p0=$posFreq[0]["$_"]; $p1=$posFreq[1]["$_"]; $p2=$posFreq[2]["$_"]
    Write-Output "  $_ : total=$t (H:$p0 T:$p1 U:$p2)"
}
Write-Output ""
Write-Output "--- Odd/Even ---"
Write-Output "  3Odd: $($oddEven['all_odd']) | 2Odd1Even: $($oddEven['two_odd']) | 1Odd2Even: $($oddEven['one_odd']) | 3Even: $($oddEven['all_even'])"
Write-Output ""
Write-Output "--- Big/Small ---"
Write-Output "  3Small: $($bigSmall['all_small']) | 2S1B: $($bigSmall['two_small']) | 1S2B: $($bigSmall['one_small']) | 3Big: $($bigSmall['all_big'])"
Write-Output ""
Write-Output "--- Sum Distribution ---"
foreach ($k in $sumKeys) { Write-Output "  Sum $k : $($sums[$k])x" }
Write-Output ""
Write-Output "--- Span Distribution ---"
0..9 | ForEach-Object { $v = if($spans["$_"]){$spans["$_"]}else{0}; Write-Output "  Span $_ : ${v}x" }
Write-Output ""
Write-Output "--- Missing Values ---"
0..9 | ForEach-Object { Write-Output "  Number $_ : $($missing['$_']) periods since last" }
Write-Output ""
Write-Output "--- 012 Road ---"
Write-Output "  Road0: $($road012['road0']) | Road1: $($road012['road1']) | Road2: $($road012['road2'])"
Write-Output ""
Write-Output "--- Hot/Cold ---"
$hot = ($sorted | Select-Object -First 3 | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ", "
$cold = ($sorted | Select-Object -Last 3 | ForEach-Object { "$($_.Key)($($_.Value))" }) -join ", "
Write-Output "  Hot: $hot"
Write-Output "  Cold: $cold"
