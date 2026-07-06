# 加权投票系统 - 根据历史准确率调整权重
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

$wuXing = @{1="Shui";6="Shui";2="Huo";7="Huo";3="Mu";8="Mu";4="Jin";9="Jin";5="Tu";0="Tu"}
$sheng = @{"Mu"="Huo";"Huo"="Tu";"Tu"="Jin";"Jin"="Shui";"Shui"="Mu"}
$posNames = @("Bai","Shi","Ge")

# Hot number transition table
$hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}

# Cold number comeback table
$coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}

# Known transition patterns
$transPattern = @{
    Bai = @{2=5; 4=2; 7=4; 8=5}
    Shi = @{2=7; 1=0; 8=1; 9=2}
    Ge = @{7=4; 6=0; 4=3; 3=2}
}

# Position frequency (from analysis)
$posFreq = @{
    Bai = @{2=23; 4=20; 6=16; 5=16; 0=14}
    Shi = @{1=22; 8=18; 2=16; 6=15; 0=15}
    Ge = @{4=20; 2=19; 6=17; 0=16; 7=16}
}

function Get-MethodVotes($hist, $histTotal, $lastHist, $method) {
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
    
    switch ($method) {
        "freq" {
            # Frequency-based narrow distance
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                $distSeq = @()
                for ($i = 0; $i -lt $histTotal - 1; $i++) {
                    if ($hist[$i].n[$pos] -eq $digit) {
                        $distSeq += ($hist[$i+1].n[$pos] - $digit)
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
        }
        
        "hot" {
            # Hot number transition
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                $count = 0
                for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) {
                    if ($hist[$i].n[$pos] -eq $digit) { $count++ }
                }
                
                if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
                    $votes[$pn][$hotTrans[$digit]] += 5
                }
            }
        }
        
        "cold" {
            # Cold number comeback
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                $lastSeen = -1
                for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
                    if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
                }
                $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
                
                if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
                    $votes[$pn][$coldTrans[$digit]] += 4
                }
            }
        }
        
        "trans" {
            # Transition pattern
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                if ($transPattern[$pn].ContainsKey($digit)) {
                    $votes[$pn][$transPattern[$pn][$digit]] += 5
                }
            }
        }
        
        "trend" {
            # Trend-based prediction
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                $distSeq = @()
                for ($i = 0; $i -lt $histTotal - 1; $i++) {
                    if ($hist[$i].n[$pos] -eq $digit) {
                        $distSeq += ($hist[$i+1].n[$pos] - $digit)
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
        }
        
        "wuxing" {
            # Wu Xing Sheng
            $lastWxGe = $wuXing[$lastHist.n[2]]
            $nextWx = $sheng[$lastWxGe]
            foreach ($n in @(0,1,2,3,4,5,6,7,8,9)) {
                if ($wuXing[$n] -eq $nextWx) {
                    $votes.Ge[$n] += 2
                }
            }
        }
        
        "yinyang" {
            # Yin-Yang balance
            $yangCount = 0
            for ($j = 0; $j -lt 3; $j++) { if ($lastHist.n[$j] % 2 -eq 1) { $yangCount++ } }
            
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
        }
        
        "posfreq" {
            # Position frequency
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                foreach ($d in $posFreq[$pn].Keys) {
                    $votes[$pn][$d] += [math]::Round($posFreq[$pn][$d] / 10)
                }
            }
        }
    }
    
    return $votes
}

# First, determine method weights by backtesting each method individually
Write-Output "=== DETERMINING METHOD WEIGHTS ==="
$methods = @("freq", "hot", "cold", "trans", "trend", "wuxing", "yinyang", "posfreq")
$methodAccuracy = @{}
$minHistory = 50

foreach ($method in $methods) {
    $correct = 0
    $totalTests = 0
    
    for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $actual = $data[$testIdx + 1]
        $histTotal = $hist.Count
        $lastHist = $hist[$histTotal-1]
        
        $votes = Get-MethodVotes $hist $histTotal $lastHist $method
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $pn = $posNames[$pos]
            $best = $votes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $predNum = $best.Key
            $actualNum = $actual.n[$pos]
            
            $totalTests++
            if ($predNum -eq $actualNum) {
                $correct++
            }
        }
    }
    
    if ($totalTests -gt 0) {
        $accuracy = [math]::Round($correct/$totalTests*100, 1)
        $methodAccuracy[$method] = $accuracy
        Write-Output ("  {0}: {1}%" -f $method, $accuracy)
    }
}
Write-Output ""

# Calculate weights based on accuracy
$weights = @{}
$totalAccuracy = 0
foreach ($method in $methods) {
    $totalAccuracy += $methodAccuracy[$method]
}

foreach ($method in $methods) {
    $weights[$method] = [math]::Round($methodAccuracy[$method] / $totalAccuracy * 10, 2)
    Write-Output ("  {0} weight: {1}" -f $method, $weights[$method])
}
Write-Output ""

# Now run weighted voting backtest
Write-Output "=== WEIGHTED VOTING BACKTEST ==="
$correct = 0
$totalTests = 0

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Collect weighted votes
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
    
    foreach ($method in $methods) {
        $methodVotes = Get-MethodVotes $hist $histTotal $lastHist $method
        $weight = $weights[$method]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $pn = $posNames[$pos]
            foreach ($d in $methodVotes[$pn].Keys) {
                $votes[$pn][$d] += $methodVotes[$pn][$d] * $weight
            }
        }
    }
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $best = $votes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($predNum -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Weighted voting backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# Current prediction with weighted voting
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

# Collect weighted votes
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

foreach ($method in $methods) {
    $methodVotes = Get-MethodVotes $data $total $last $method
    $weight = $weights[$method]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        foreach ($d in $methodVotes[$pn].Keys) {
            $votes[$pn][$d] += $methodVotes[$pn][$d] * $weight
        }
    }
}

Write-Output ""
Write-Output "Vote results:"
foreach ($pn in $posNames) {
    $sorted = $votes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $topStr)
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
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
            }
        }
    }
}

$top5 = $combos | Sort-Object { $_.votes } -Descending | Select-Object -First 5
$pickNum = 1
foreach ($c in $top5) {
    Write-Output "$pickNum. $($c.num) ($($c.votes) votes)"
    $pickNum++
}
