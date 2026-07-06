# 综合投票预测系统
# 整合所有分析方法，投票决定最终预测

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

# Five Elements
$wuXing = @{1="Shui";6="Shui";2="Huo";7="Huo";3="Mu";8="Mu";4="Jin";9="Jin";5="Tu";0="Tu"}
$sheng = @{"Mu"="Huo";"Huo"="Tu";"Tu"="Jin";"Jin"="Shui";"Shui"="Mu"}

# Luo Shu
$luoShu = @{
    4=@(0,0);9=@(0,1);2=@(0,2)
    3=@(1,0);5=@(1,1);7=@(1,2)
    8=@(2,0);1=@(2,1);6=@(2,2)
    0=@(1,1)
}

$last = $data[$total-1]
Write-Output "=== Comprehensive Voting System ==="
Write-Output "Current: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
Write-Output ""

# Collect votes for each position
$posNames = @("Bai","Shi","Ge")
$votes = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $votes.Bai[$d] = 0
    $votes.Shi[$d] = 0
    $votes.Ge[$d] = 0
}

# Method 1: Frequency-based narrow distance
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $distSeq += ($data[$i+1].n[$pos] - $digit)
        }
    }
    
    if ($distSeq.Count -ge 3) {
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
        foreach ($t in $top) {
            $nextNum = $digit + $t.Key
            if ($nextNum -ge 0 -and $nextNum -le 9) {
                $votes[$pn][$nextNum] += $t.Value
            }
        }
    }
}

# Method 2: Trend-based prediction
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $distSeq += ($data[$i+1].n[$pos] - $digit)
        }
    }
    
    if ($distSeq.Count -ge 5) {
        $n = [math]::Min(5, $distSeq.Count)
        $recent = $distSeq[($distSeq.Count-$n)..($distSeq.Count-1)]
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0
        for ($k = 0; $k -lt $n; $k++) {
            $x = $k; $y = $recent[$k]
            $sumX += $x; $sumY += $y; $sumXY += ($x * $y); $sumX2 += ($x * $x)
        }
        $denom = $n * $sumX2 - $sumX * $sumX
        if ($denom -ne 0) {
            $slope = ($n * $sumXY - $sumX * $sumY) / $denom
            if ([math]::Abs($slope) -gt 0.3) {
                $nextDist = [math]::Round($recent[$n-1] + $slope)
                $nextNum = $digit + $nextDist
                if ($nextNum -ge 0 -and $nextNum -le 9) {
                    $votes[$pn][$nextNum] += 3
                }
            }
        }
    }
}

# Method 3: Transition pattern
$transPattern = @{
    Bai = @{2=5; 4=2; 7=4; 8=5}
    Shi = @{2=7; 1=0; 8=1; 9=2}
    Ge = @{7=4; 6=0; 4=3; 3=2}
}

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    if ($transPattern[$pn].ContainsKey($digit)) {
        $nextNum = $transPattern[$pn][$digit]
        $votes[$pn][$nextNum] += 5
    }
}

# Method 4: Wu Xing Sheng
$lastWxGe = $wuXing[$last.n[2]]
$nextWx = $sheng[$lastWxGe]
foreach ($n in @(0,1,2,3,4,5,6,7,8,9)) {
    if ($wuXing[$n] -eq $nextWx) {
        $votes.Ge[$n] += 2
    }
}

# Method 5: Yin-Yang balance
$yangCount = 0
for ($j = 0; $j -lt 3; $j++) { if ($last.n[$j] % 2 -eq 1) { $yangCount++ } }

if ($yangCount -gt 1) {
    # Next should lean Yin (even)
    for ($d = 0; $d -le 9; $d += 2) {
        $votes.Bai[$d] += 1
        $votes.Shi[$d] += 1
        $votes.Ge[$d] += 1
    }
} else {
    # Next should lean Yang (odd)
    for ($d = 1; $d -le 9; $d += 2) {
        $votes.Bai[$d] += 1
        $votes.Shi[$d] += 1
        $votes.Ge[$d] += 1
    }
}

# Method 6: Luo Shu neighbors
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $lsPos = $luoShu[$last.n[$pos]]
    
    for ($dx = -1; $dx -le 1; $dx++) {
        for ($dy = -1; $dy -le 1; $dy++) {
            if ($dx -eq 0 -and $dy -eq 0) { continue }
            $nx = $lsPos[0] + $dx; $ny = $lsPos[1] + $dy
            if ($nx -ge 0 -and $nx -le 2 -and $ny -ge 0 -and $ny -le 2) {
                foreach ($num in $luoShu.Keys) {
                    if ($luoShu[$num][0] -eq $nx -and $luoShu[$num][1] -eq $ny) {
                        $votes[$pn][$num] += 1
                    }
                }
            }
        }
    }
}

# Method 7: Sum tail constraint
$lastSum = $last.n[0] + $last.n[1] + $last.n[2]
$lastTail = $lastSum % 10

$stDist = @()
for ($i = 0; $i -lt $total - 1; $i++) {
    $s = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    if ($s % 10 -eq $lastTail) {
        $nextS = $data[$i+1].n[0] + $data[$i+1].n[1] + $data[$i+1].n[2]
        $stDist += (($nextS % 10) - $lastTail)
    }
}

if ($stDist.Count -ge 3) {
    $freq = @{}
    foreach ($d in $stDist) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    $predTail = ($lastTail + $top.Key) % 10
    if ($predTail -lt 0) { $predTail += 10 }
    
    Write-Output "Sum tail prediction: $predTail"
    
    # Boost numbers that help achieve this sum tail
    # This is complex, so we'll just note it
}

# Output votes
Write-Output ""
Write-Output "===== VOTE RESULTS ====="
foreach ($pn in $posNames) {
    Write-Output "$pn votes:"
    $sorted = $votes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    foreach ($v in $sorted) {
        Write-Output "  $($v.Key): $($v.Value) votes"
    }
    Write-Output ""
}

# Find best combination
Write-Output "===== BEST COMBINATIONS ====="
$baiTop = $votes.Bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$shiTop = $votes.Shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$geTop = $votes.Ge.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3

$combos = @()
foreach ($b in $baiTop) {
    foreach ($s in $shiTop) {
        foreach ($g in $geTop) {
            $totalVotes = $b.Value + $s.Value + $g.Value
            $combos += @{
                num = "$($b.Key)$($s.Key)$($g.Key)"
                votes = $totalVotes
                bai = $b.Key
                shi = $s.Key
                ge = $g.Key
            }
        }
    }
}

$topCombos = $combos | Sort-Object { $_.votes } -Descending | Select-Object -First 10
foreach ($c in $topCombos) {
    $sum = $c.bai + $c.shi + $c.ge
    $tail = $sum % 10
    $span = (@($c.bai,$c.shi,$c.ge) | Measure-Object -Maximum).Maximum - (@($c.bai,$c.shi,$c.ge) | Measure-Object -Minimum).Minimum
    Write-Output "  $($c.num): $($c.votes) votes (sum=$sum tail=$tail span=$span)"
}
