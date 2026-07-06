# 福彩3D每日预测系统 - 凉夏
# 每天18:00运行，生成预测并发送给老板

param(
    [string]$Mode = "predict"  # "predict" or "result"
)

$ErrorActionPreference = "SilentlyContinue"

# Load data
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
$posNames = @("Bai","Shi","Ge")

# ===== PREDICTION MODE =====
if ($Mode -eq "predict") {
    Write-Output "=== FC3D Prediction ==="
    Write-Output "Based on: $($total) periods"
    Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
    Write-Output ""
    
    # Collect votes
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
        for ($d = 0; $d -le 9; $d += 2) {
            $votes.Bai[$d] += 1
            $votes.Shi[$d] += 1
            $votes.Ge[$d] += 1
        }
    } else {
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
    
    # Get top candidates for each position
    $baiTop = $votes.Bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    $shiTop = $votes.Shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    $geTop = $votes.Ge.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    
    # Generate 5 straight picks
    Write-Output "===== 5 Straight Picks ====="
    $straightPicks = @()
    $used = @{}
    
    foreach ($b in $baiTop) {
        foreach ($s in $shiTop) {
            foreach ($g in $geTop) {
                $num = "$($b.Key)$($s.Key)$($g.Key)"
                $totalVotes = $b.Value + $s.Value + $g.Value
                if (-not $used.ContainsKey($num)) {
                    $used[$num] = $true
                    $straightPicks += @{
                        num = $num
                        votes = $totalVotes
                        bai = $b.Key
                        shi = $s.Key
                        ge = $g.Key
                    }
                }
            }
        }
    }
    
    $top5 = $straightPicks | Sort-Object { $_.votes } -Descending | Select-Object -First 5
    $pickNum = 1
    foreach ($p in $top5) {
        $sum = $p.bai + $p.shi + $p.ge
        $tail = $sum % 10
        $span = (@($p.bai,$p.shi,$p.ge) | Measure-Object -Maximum).Maximum - (@($p.bai,$p.shi,$p.ge) | Measure-Object -Minimum).Minimum
        Write-Output "$pickNum. $($p.num) (votes=$($p.votes) sum=$sum tail=$tail span=$span)"
        $pickNum++
    }
    Write-Output ""
    
    # Generate Group 6 combinations
    Write-Output "===== Group 6 Combinations ====="
    
    # Collect all candidate numbers
    $allCandidates = @()
    foreach ($b in $baiTop) { $allCandidates += $b.Key }
    foreach ($s in $shiTop) { $allCandidates += $s.Key }
    foreach ($g in $geTop) { $allCandidates += $g.Key }
    $uniqueCandidates = $allCandidates | Sort-Object -Unique
    
    Write-Output "Candidate digits: $($uniqueCandidates -join ',')"
    Write-Output ""
    
    # 5-code Group 6
    if ($uniqueCandidates.Count -ge 5) {
        $combos5 = @()
        for ($a = 0; $a -lt $uniqueCandidates.Count - 4; $a++) {
            for ($b = $a+1; $b -lt $uniqueCandidates.Count - 3; $b++) {
                for ($c = $b+1; $c -lt $uniqueCandidates.Count - 2; $c++) {
                    for ($d = $c+1; $d -lt $uniqueCandidates.Count - 1; $d++) {
                        for ($e = $d+1; $e -lt $uniqueCandidates.Count; $e++) {
                            $combos5 += "$($uniqueCandidates[$a])$($uniqueCandidates[$b])$($uniqueCandidates[$c])$($uniqueCandidates[$d])$($uniqueCandidates[$e])"
                        }
                    }
                }
            }
        }
        Write-Output "5-code Group 6: $($combos5[0..4] -join ' | ')"
    }
    
    # 6-code Group 6
    if ($uniqueCandidates.Count -ge 6) {
        $combos6 = @()
        for ($a = 0; $a -lt $uniqueCandidates.Count - 5; $a++) {
            for ($b = $a+1; $b -lt $uniqueCandidates.Count - 4; $b++) {
                for ($c = $b+1; $c -lt $uniqueCandidates.Count - 3; $c++) {
                    for ($d = $c+1; $d -lt $uniqueCandidates.Count - 2; $d++) {
                        for ($e = $d+1; $e -lt $uniqueCandidates.Count - 1; $e++) {
                            for ($f = $e+1; $f -lt $uniqueCandidates.Count; $f++) {
                                $combos6 += "$($uniqueCandidates[$a])$($uniqueCandidates[$b])$($uniqueCandidates[$c])$($uniqueCandidates[$d])$($uniqueCandidates[$e])$($uniqueCandidates[$f])"
                            }
                        }
                    }
                }
            }
        }
        Write-Output "6-code Group 6: $($combos6[0..4] -join ' | ')"
    }
    
    # 7-code Group 6
    if ($uniqueCandidates.Count -ge 7) {
        $combos7 = @()
        for ($a = 0; $a -lt $uniqueCandidates.Count - 6; $a++) {
            for ($b = $a+1; $b -lt $uniqueCandidates.Count - 5; $b++) {
                for ($c = $b+1; $c -lt $uniqueCandidates.Count - 4; $c++) {
                    for ($d = $c+1; $d -lt $uniqueCandidates.Count - 3; $d++) {
                        for ($e = $d+1; $e -lt $uniqueCandidates.Count - 2; $e++) {
                            for ($f = $e+1; $f -lt $uniqueCandidates.Count - 1; $f++) {
                                for ($g = $f+1; $g -lt $uniqueCandidates.Count; $g++) {
                                    $combos7 += "$($uniqueCandidates[$a])$($uniqueCandidates[$b])$($uniqueCandidates[$c])$($uniqueCandidates[$d])$($uniqueCandidates[$e])$($uniqueCandidates[$f])$($uniqueCandidates[$g])"
                                }
                            }
                        }
                    }
                }
            }
        }
        Write-Output "7-code Group 6: $($combos7[0..4] -join ' | ')"
    }
    Write-Output ""
    
    # Reasoning
    Write-Output "===== Reasoning ====="
    Write-Output "1. Narrow Distance: bai=$($last.n[0]) freq pattern, shi=$($last.n[1]) freq pattern, ge=$($last.n[2]) freq pattern"
    Write-Output "2. Trend: slope analysis for each position"
    Write-Output "3. Transition: known high-frequency transitions"
    Write-Output "4. WuXing: ge=$($wuXing[$last.n[2]]) -> sheng=$nextWx (numbers: 4,9)"
    Write-Output "5. YinYang: current=$yangCount yang, lean $(if($yangCount -gt 1){'yin(even)'}else{'yang(odd)'})"
    Write-Output "6. LuoShu: neighbor positions"
}

# ===== RESULT CHECK MODE =====
if ($Mode -eq "result") {
    Write-Output "=== Checking Latest Result ==="
    Write-Output "Latest data: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
}
