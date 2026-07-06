# 改进版回测：趋势预测 vs 频率预测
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

$posNames = @("bai","shi","ge")
$minHistory = 20

# Test different prediction methods
$methods = @("freq","trend","cycle","combined")
$results = @{}
foreach ($m in $methods) { $results[$m] = @{bai=0;shi=0;ge=0;total=0} }

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $digit = $hist[$histTotal-1].n[$pos]
        
        # Build distance sequence
        $distSeq = @()
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $distSeq += ($hist[$i+1].n[$pos] - $digit)
            }
        }
        
        if ($distSeq.Count -lt 5) { continue }
        
        $actualNum = $actual.n[$pos]
        
        # Method 1: Frequency (most common distance)
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        $topFreq = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predFreq = $digit + $topFreq.Key
        $results["freq"].total++
        if ($predFreq -eq $actualNum) { $results["freq"][$pn]++ }
        
        # Method 2: Trend (linear regression on last N distances)
        $n = [math]::Min(6, $distSeq.Count)
        $recent = $distSeq[($distSeq.Count-$n)..($distSeq.Count-1)]
        $sumX = 0; $sumY = 0; $sumXY = 0; $sumX2 = 0
        for ($k = 0; $k -lt $n; $k++) {
            $x = $k; $y = $recent[$k]
            $sumX += $x; $sumY += $y; $sumXY += ($x * $y); $sumX2 += ($x * $x)
        }
        $denom = $n * $sumX2 - $sumX * $sumX
        if ($denom -ne 0) {
            $slope = ($n * $sumXY - $sumX * $sumY) / $denom
            $predTrend = [math]::Round($digit + $recent[$n-1] + $slope)
            if ($predTrend -ge 0 -and $predTrend -le 9) {
                $results["trend"].total++
                if ($predTrend -eq $actualNum) { $results["trend"][$pn]++ }
            }
        }
        
        # Method 3: Cycle (if last N distances repeat)
        if ($distSeq.Count -ge 6) {
            $last4 = $distSeq[($distSeq.Count-4)..($distSeq.Count-1)]
            for ($cycle = 2; $cycle -le 2; $cycle++) {
                $match = $true
                for ($k = $cycle; $k -lt $last4.Count; $k++) {
                    if ($last4[$k] -ne $last4[$k % $cycle]) { $match = $false; break }
                }
                if ($match) {
                    $nextDist = $last4[$last4.Count % $cycle]
                    $predCycle = $digit + $nextDist
                    if ($predCycle -ge 0 -and $predCycle -le 9) {
                        $results["cycle"].total++
                        if ($predCycle -eq $actualNum) { $results["cycle"][$pn]++ }
                    }
                }
            }
        }
        
        # Method 4: Combined (vote from all methods)
        $votes = @{}
        # Freq vote
        if (-not $votes.ContainsKey($predFreq)) { $votes[$predFreq] = 0 }
        $votes[$predFreq] += $topFreq.Value
        # Trend vote
        if ($predTrend -ge 0 -and $predTrend -le 9) {
            if (-not $votes.ContainsKey($predTrend)) { $votes[$predTrend] = 0 }
            $votes[$predTrend] += 2
        }
        # Cycle vote
        if ($predCycle -ge 0 -and $predCycle -le 9) {
            if (-not $votes.ContainsKey($predCycle)) { $votes[$predCycle] = 0 }
            $votes[$predCycle] += 3
        }
        
        $topVote = $votes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predCombined = $topVote.Key
        $results["combined"].total++
        if ($predCombined -eq $actualNum) { $results["combined"][$pn]++ }
    }
}

Write-Output "=== IMPROVED BACKTESTING ==="
Write-Output ""
foreach ($method in $methods) {
    $r = $results[$method]
    if ($r.total -gt 0) {
        $totalAcc = [math]::Round(($r.bai + $r.shi + $r.ge) / ($r.total * 3) * 100, 1)
        Write-Output "$method ($($r.total) tests):"
        Write-Output "  Bai: $($r.bai) / $([math]::Round($r.total)) = $([math]::Round($r.bai/$r.total*100,1))%"
        Write-Output "  Shi: $($r.shi) / $([math]::Round($r.total)) = $([math]::Round($r.shi/$r.total*100,1))%"
        Write-Output "  Ge: $($r.ge) / $([math]::Round($r.total)) = $([math]::Round($r.ge/$r.total*100,1))%"
        Write-Output "  Overall: $totalAcc%"
        Write-Output ""
    }
}
