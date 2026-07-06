# 多维度联合预测回测系统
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

# Calculate metrics
$metrics = @()
for ($i = 0; $i -lt $total; $i++) {
    $sum = $data[$i].n[0] + $data[$i].n[1] + $data[$i].n[2]
    $metrics += @{
        period = $data[$i].period
        nums = $data[$i].n
        sum = $sum
        sumTail = $sum % 10
        span = ($data[$i].n | Measure-Object -Maximum).Maximum - ($data[$i].n | Measure-Object -Minimum).Minimum
        odd = ($data[$i].n | Where-Object { $_ % 2 -eq 1 }).Count
    }
}

Write-Output "=== BACKTESTING: Multi-dimensional Model ==="
Write-Output "Data: $total periods"
Write-Output ""

# For each period from 30 onwards, predict next period
$minHistory = 30
$hits = @{
    sumTail = 0
    span = 0
    bai = 0
    shi = 0
    ge = 0
    combo = 0
}
$totalTests = 0

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $histMet = $metrics[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $actualMet = $metrics[$testIdx + 1]
    $histTotal = $hist.Count
    
    $lastMet = $histMet[$histTotal - 1]
    $totalTests++
    
    # Predict sum tail
    $stDist = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($histMet[$i].sumTail -eq $lastMet.sumTail) {
            $stDist += ($histMet[$i+1].sumTail - $lastMet.sumTail)
        }
    }
    if ($stDist.Count -ge 3) {
        $freq = @{}
        foreach ($d in $stDist) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predTail = ($lastMet.sumTail + $top.Key) % 10
        if ($predTail -lt 0) { $predTail += 10 }
        if ($predTail -eq $actualMet.sumTail) { $hits.sumTail++ }
    }
    
    # Predict span
    $spDist = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($histMet[$i].span -eq $lastMet.span) {
            $spDist += ($histMet[$i+1].span - $lastMet.span)
        }
    }
    if ($spDist.Count -ge 3) {
        $freq = @{}
        foreach ($d in $spDist) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predSpan = $lastMet.span + $top.Key
        if ($predSpan -ge 0 -and $predSpan -le 9 -and $predSpan -eq $actualMet.span) { $hits.span++ }
    }
    
    # Predict each position
    $posNames = @("bai","shi","ge")
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digit = $lastMet.nums[$pos]
        $distSeq = @()
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $distSeq += ($hist[$i+1].n[$pos] - $digit)
            }
        }
        if ($distSeq.Count -ge 3) {
            $freq = @{}
            foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
            $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $predNum = $digit + $top.Key
            if ($predNum -ge 0 -and $predNum -le 9) {
                if ($predNum -eq $actual.n[$pos]) {
                    $hits[$posNames[$pos]]++
                }
            }
        }
    }
    
    # Combo prediction: if sumTail AND span are correct, check if any number matches
    # (This is a simplified combo check)
}

Write-Output "Results ($totalTests tests):"
Write-Output "  SumTail accuracy: $($hits.sumTail) / $totalTests = $([math]::Round($hits.sumTail/$totalTests*100,1))%"
Write-Output "  Span accuracy: $($hits.span) / $totalTests = $([math]::Round($hits.span/$totalTests*100,1))%"
Write-Output "  Bai accuracy: $($hits.bai) / $totalTests = $([math]::Round($hits.bai/$totalTests*100,1))%"
Write-Output "  Shi accuracy: $($hits.shi) / $totalTests = $([math]::Round($hits.shi/$totalTests*100,1))%"
Write-Output "  Ge accuracy: $($hits.ge) / $totalTests = $([math]::Round($hits.ge/$totalTests*100,1))%"
Write-Output ""

# Random baseline
Write-Output "Random baseline:"
Write-Output "  SumTail: 10% (1/10)"
Write-Output "  Span: ~11% (1/9)"
Write-Output "  Position: 10% (1/10)"
