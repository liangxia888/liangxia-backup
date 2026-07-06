# 窄距规律完整分析系统
# 功能：挖掘窄距模式 + 历史回测 + 预测

$ErrorActionPreference = "SilentlyContinue"

# === Load Data ===
$allLines = @()
Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8 | ForEach-Object { $allLines += $_ }

$data = @()
$seen = @{}
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $p = $matches[1]
        if (-not $seen.ContainsKey($p)) {
            $seen[$p] = $true
            $data += @{ period = $p; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
        }
    }
}
$data = $data | Sort-Object { $_.period }
$total = $data.Count
Write-Output "=== Loaded $total periods ==="
Write-Output ""

# === Build Distance Sequences ===
# For each position, for each digit, collect distance sequences
$distSeqs = @{} # key = "pos-digit", value = array of distances
$posNames = @("bai","shi","ge")

for ($pos = 0; $pos -lt 3; $pos++) {
    for ($digit = 0; $digit -le 9; $digit++) {
        $key = "$pos-$digit"
        $distSeqs[$key] = @()
    }
}

for ($pos = 0; $pos -lt 3; $pos++) {
    for ($i = 0; $i -lt $data.Count - 1; $i++) {
        $digit = $data[$i].n[$pos]
        $next_ = $data[$i+1].n[$pos]
        $key = "$pos-$digit"
        $distSeqs[$key] += ($next_ - $digit)
    }
}

# === Pattern Detection ===
function Find-Patterns($distSeq, $posName, $digit) {
    $results = @()
    $n = $distSeq.Count
    if ($n -lt 3) { return $results }
    
    # 1. Arithmetic Progression (AP) detection - last N distances
    for ($len = 3; $len -le [math]::Min(6, $n); $len++) {
        $start = $n - $len
        $dists = $distSeq[$start..($n-1)]
        
        $delta = $dists[1] - $dists[0]
        $isAP = $true
        for ($k = 2; $k -lt $dists.Count; $k++) {
            if ($dists[$k] - $dists[$k-1] -ne $delta) { $isAP = $false; break }
        }
        if ($isAP -and $delta -ne 0) {
            $nextDist = $dists[$dists.Count-1] + $delta
            $nextNum = $digit + $nextDist
            if ($nextNum -ge 0 -and $nextNum -le 9) {
                $results += @{
                    type = "AP"
                    digit = $digit
                    pos = $posName
                    pattern = $dists -join ","
                    delta = $delta
                    nextDist = $nextDist
                    nextNum = $nextNum
                    confidence = $len / $n
                }
            }
        }
    }
    
    # 2. Cycle detection - last N distances repeat
    if ($n -ge 4) {
        for ($cycle = 2; $cycle -le [math]::Floor($n/2); $cycle++) {
            $match = $true
            for ($k = $cycle; $k -lt $n; $k++) {
                if ($distSeq[$k] -ne $distSeq[$k % $cycle]) { $match = $false; break }
            }
            if ($match) {
                $nextDist = $distSeq[$n % $cycle]
                $nextNum = $digit + $nextDist
                if ($nextNum -ge 0 -and $nextNum -le 9) {
                    $cycStr = ($distSeq[0..($cycle-1)]) -join ","
                    $results += @{
                        type = "CYCLE"
                        digit = $digit
                        pos = $posName
                        pattern = $cycStr
                        nextDist = $nextDist
                        nextNum = $nextNum
                        confidence = $cycle / $n
                    }
                }
            }
        }
    }
    
    # 3. Trend detection - linear regression on recent distances
    if ($n -ge 4) {
        $recent = [math]::Min(6, $n)
        $start = $n - $recent
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0
        for ($k = 0; $k -lt $recent; $k++) {
            $x = $k; $y = $distSeq[$start + $k]
            $sumX += $x; $sumY += $y; $sumXY += ($x * $y); $sumX2 += ($x * $x)
        }
        $slope = ($recent * $sumXY - $sumX * $sumY) / ($recent * $sumX2 - $sumX * $sumX)
        if ([math]::Abs($slope) -gt 0.3) {
            $nextDist = [math]::Round($distSeq[$n-1] + $slope)
            $nextNum = $digit + $nextDist
            if ($nextNum -ge 0 -and $nextNum -le 9) {
                $results += @{
                    type = "TREND"
                    digit = $digit
                    pos = $posName
                    slope = [math]::Round($slope, 2)
                    lastDist = $distSeq[$n-1]
                    nextDist = $nextDist
                    nextNum = $nextNum
                    confidence = [math]::Min(1, [math]::Abs($slope))
                }
            }
        }
    }
    
    # 4. Frequency-based prediction
    $freq = @{}
    foreach ($d in $distSeq) {
        if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }
        $freq[$d]++
    }
    $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    foreach ($t in $top) {
        if ($t.Value -ge 2) {
            $nextNum = $digit + $t.Key
            if ($nextNum -ge 0 -and $nextNum -le 9) {
                $results += @{
                    type = "FREQ"
                    digit = $digit
                    pos = $posName
                    dist = $t.Key
                    count = $t.Value
                    total = $n
                    pct = [math]::Round($t.Value / $n * 100, 1)
                    nextNum = $nextNum
                    confidence = $t.Value / $n
                }
            }
        }
    }
    
    return $results
}

# === Backtesting ===
Write-Output "=== BACKTESTING ==="
Write-Output ""

$correct = 0
$wrong = 0
$predictions = @()

for ($i = 10; $i -lt $data.Count - 1; $i++) {
    $testData = $data[0..$i]
    $actual = $data[$i+1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digit = $testData[$testData.Count-1].n[$pos]
        $actualNum = $actual.n[$pos]
        
        # Build distance sequence up to this point
        $ds = @()
        for ($j = 0; $j -lt $testData.Count - 1; $j++) {
            if ($testData[$j].n[$pos] -eq $digit) {
                $ds += ($testData[$j+1].n[$pos] - $digit)
            }
        }
        
        if ($ds.Count -lt 3) { continue }
        
        # Check AP pattern
        for ($len = 3; $len -le [math]::Min(5, $ds.Count); $len++) {
            $start = $ds.Count - $len
            $dists = $ds[$start..($ds.Count-1)]
            $delta = $dists[1] - $dists[0]
            $isAP = $true
            for ($k = 2; $k -lt $dists.Count; $k++) {
                if ($dists[$k] - $dists[$k-1] -ne $delta) { $isAP = $false; break }
            }
            if ($isAP -and $delta -ne 0) {
                $nextDist = $dists[$dists.Count-1] + $delta
                $pred = $digit + $nextDist
                if ($pred -ge 0 -and $pred -le 9) {
                    if ($pred -eq $actualNum) { $correct++ } else { $wrong++ }
                    $predictions += @{
                        period = $actual.period
                        pos = $posNames[$pos]
                        digit = $digit
                        predicted = $pred
                        actual = $actualNum
                        hit = ($pred -eq $actualNum)
                        pattern = "AP:$($dists -join ',')"
                    }
                }
            }
        }
        
        # Check cycle pattern
        if ($ds.Count -ge 4) {
            for ($cycle = 2; $cycle -le 2; $cycle++) {
                $match = $true
                for ($k = $cycle; $k -lt $ds.Count; $k++) {
                    if ($ds[$k] -ne $ds[$k % $cycle]) { $match = $false; break }
                }
                if ($match) {
                    $nextDist = $ds[$ds.Count % $cycle]
                    $pred = $digit + $nextDist
                    if ($pred -ge 0 -and $pred -le 9) {
                        if ($pred -eq $actualNum) { $correct++ } else { $wrong++ }
                        $predictions += @{
                            period = $actual.period
                            pos = $posNames[$pos]
                            digit = $digit
                            predicted = $pred
                            actual = $actualNum
                            hit = ($pred -eq $actualNum)
                            pattern = "CYCLE:$($ds[0..($cycle-1)] -join ',')"
                        }
                    }
                }
            }
        }
    }
}

$totalPred = $correct + $wrong
$hitRate = if ($totalPred -gt 0) { [math]::Round($correct / $totalPred * 100, 1) } else { 0 }
Write-Output "Total predictions: $totalPred"
Write-Output "Correct: $correct"
Write-Output "Wrong: $wrong"
Write-Output "Hit rate: $hitRate%"
Write-Output ""

# Show best patterns
Write-Output "=== BEST PATTERNS (by hit rate) ==="
Write-Output ""
$patternStats = @{}
foreach ($p in $predictions) {
    $key = "$($p.pos)-$($p.digit)-$($p.pattern)"
    if (-not $patternStats.ContainsKey($key)) {
        $patternStats[$key] = @{ pos=$p.pos; digit=$p.digit; pattern=$p.pattern; hit=0; total=0 }
    }
    $patternStats[$key].total++
    if ($p.hit) { $patternStats[$key].hit++ }
}

$bestPatterns = $patternStats.Values | Where-Object { $_.total -ge 2 } | Sort-Object { $_.hit / $_.total } -Descending | Select-Object -First 20
foreach ($bp in $bestPatterns) {
    $rate = [math]::Round($bp.hit / $bp.total * 100, 1)
    Write-Output "  $($bp.pos)-$($bp.digit) pattern=$($bp.pattern) hit=$($bp.hit)/$($bp.total) = $rate%"
}
Write-Output ""

# === Current Predictions ===
Write-Output "=== CURRENT PREDICTIONS (2026151) ==="
Write-Output ""
$last = $data[$data.Count-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"
Write-Output ""

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    $ds = @()
    for ($i = 0; $i -lt $data.Count - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $ds += ($data[$i+1].n[$pos] - $digit)
        }
    }
    
    Write-Output "$pn=$digit dist_seq=[$($ds -join ',')]"
    
    # Find all patterns
    $patterns = Find-Patterns $ds $pn $digit
    foreach ($p in $patterns) {
        switch ($p.type) {
            "AP" { Write-Output "  AP: pattern=$($p.pattern) delta=$($p.delta) => predict=$($p.nextNum)" }
            "CYCLE" { Write-Output "  CYCLE: pattern=$($p.pattern) => predict=$($p.nextNum)" }
            "TREND" { Write-Output "  TREND: slope=$($p.slope) last=$($p.lastDist) => predict=$($p.nextNum)" }
            "FREQ" { Write-Output "  FREQ: dist=$($p.dist) count=$($p.count)/$($p.total) ($($p.pct)%) => predict=$($p.nextNum)" }
        }
    }
    Write-Output ""
}

# Save results
$resultsFile = "D:\OpenClaw\data\.openclaw\workspace\data\narrow-distance-results.txt"
$output = @()
$output += "=== Narrow Distance Analysis Results ==="
$output += "Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
$output += "Data: $total periods"
$output += "Backtest hit rate: $hitRate%"
$output += ""
$output += "Best patterns:"
foreach ($bp in $bestPatterns) {
    $rate = [math]::Round($bp.hit / $bp.total * 100, 1)
    $output += "  $($bp.pos)-$($bp.digit) $($bp.pattern) hit=$($bp.hit)/$($bp.total) = $rate%"
}
$output | Out-File $resultsFile -Encoding UTF8
Write-Output "Results saved to $resultsFile"
