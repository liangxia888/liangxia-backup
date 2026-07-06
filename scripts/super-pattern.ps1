# 超级模式匹配 - 凉夏进化版4.0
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

Write-Output "=== SUPER PATTERN MATCHING ==="
Write-Output ""

# === 1. SEQUENCE PATTERN ===
Write-Output "===== 1. SEQUENCE PATTERN ====="
# Look for repeating sequences of length 2, 3, 4
$seqLen = 3
$seqFreq = @{}
for ($i = 0; $i -lt $total - $seqLen; $i++) {
    $seq = ""
    for ($j = 0; $j -lt $seqLen; $j++) {
        $seq += "$($data[$i+$j].n[0])$($data[$i+$j].n[1])$($data[$i+$j].n[2])"
        if ($j -lt $seqLen - 1) { $seq += "-" }
    }
    if (-not $seqFreq.ContainsKey($seq)) { $seqFreq[$seq] = 0 }
    $seqFreq[$seq]++
}

$commonSeq = $seqFreq.GetEnumerator() | Where-Object { $_.Value -ge 2 } | Sort-Object Value -Descending | Select-Object -First 5
Write-Output "Common sequences (length $seqLen, appear 2+ times):"
foreach ($s in $commonSeq) {
    Write-Output "  $($s.Key): $($s.Value)x"
}
Write-Output ""

# === 2. DIGIT CYCLE ANALYSIS ===
Write-Output "===== 2. DIGIT CYCLE ANALYSIS ====="
# For each position, find the cycle length of each digit
$posNames = @("Bai","Shi","Ge")
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn cycles:"
    
    for ($digit = 0; $digit -le 9; $digit++) {
        $appearances = @()
        for ($i = 0; $i -lt $total; $i++) {
            if ($data[$i].n[$pos] -eq $digit) {
                $appearances += $i
            }
        }
        
        if ($appearances.Count -ge 3) {
            $gaps = @()
            for ($i = 1; $i -lt $appearances.Count; $i++) {
                $gaps += ($appearances[$i] - $appearances[$i-1])
            }
            $avgGap = [math]::Round(($gaps | Measure-Object -Average).Average, 1)
            $lastGap = $total - 1 - $appearances[$appearances.Count-1]
            
            if ($avgGap -gt 0) {
                Write-Output ("  {0}: avg_cycle={1}, last_gap={2}, count={3}" -f $digit, $avgGap, $lastGap, $appearances.Count)
            }
        }
    }
}
Write-Output ""

# === 3. DIGIT CLUSTER ANALYSIS ===
Write-Output "===== 3. DIGIT CLUSTER ANALYSIS ====="
# When a digit appears, does it tend to appear again soon?
$clusterFreq = @{}
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $clusterFreq[$pn] = @{}
    
    for ($digit = 0; $digit -le 9; $digit++) {
        $clusterFreq[$pn][$digit] = @{
            count = 0
            clusters = @()
        }
        
        $inCluster = $false
        $clusterSize = 0
        
        for ($i = 0; $i -lt $total; $i++) {
            if ($data[$i].n[$pos] -eq $digit) {
                if (-not $inCluster) {
                    $inCluster = $true
                    $clusterSize = 1
                } else {
                    $clusterSize++
                }
            } else {
                if ($inCluster) {
                    $clusterFreq[$pn][$digit].count++
                    $clusterFreq[$pn][$digit].clusters += $clusterSize
                    $inCluster = $false
                }
            }
        }
    }
}

Write-Output "Digit clusters (consecutive appearances):"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output ("{0}:" -f $pn)
    
    $hasClusters = $false
    for ($digit = 0; $digit -le 9; $digit++) {
        if ($clusterFreq[$pn][$digit].count -gt 0) {
            $avgCluster = [math]::Round(($clusterFreq[$pn][$digit].clusters | Measure-Object -Average).Average, 1)
            if ($avgCluster -gt 1.1) {
                Write-Output ("  {0}: avg_cluster={1}, count={2}" -f $digit, $avgCluster, $clusterFreq[$pn][$digit].count)
                $hasClusters = $true
            }
        }
    }
    if (-not $hasClusters) {
        Write-Output "  No significant clusters"
    }
}
Write-Output ""

# === 4. DIGIT TRANSITION MATRIX ===
Write-Output "===== 4. DIGIT TRANSITION MATRIX ====="
# For each position, create a transition matrix
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn transition matrix:"
    
    $matrix = @{}
    for ($d1 = 0; $d1 -le 9; $d1++) {
        $matrix[$d1] = @{}
        for ($d2 = 0; $d2 -le 9; $d2++) {
            $matrix[$d1][$d2] = 0
        }
    }
    
    for ($i = 0; $i -lt $total - 1; $i++) {
        $d1 = $data[$i].n[$pos]
        $d2 = $data[$i+1].n[$pos]
        $matrix[$d1][$d2]++
    }
    
    # Find strongest transitions
    $strongTrans = @()
    for ($d1 = 0; $d1 -le 9; $d1++) {
        for ($d2 = 0; $d2 -le 9; $d2++) {
            if ($matrix[$d1][$d2] -ge 3) {
                $strongTrans += @{
                    from = $d1
                    to = $d2
                    count = $matrix[$d1][$d2]
                }
            }
        }
    }
    
    $topTrans = $strongTrans | Sort-Object { $_.count } -Descending | Select-Object -First 5
    foreach ($t in $topTrans) {
        Write-Output "  $($t.from) -> $($t.to): $($t.count)x"
    }
}
Write-Output ""

# === 5. BACKTEST WITH TRANSITION MATRIX ===
Write-Output "===== 5. BACKTEST WITH TRANSITION MATRIX ==="
$correct = 0
$totalTests = 0
$minHistory = 30

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $digit = $lastHist.n[$pos]
        
        # Build transition matrix from history
        $trans = @{}
        for ($d = 0; $d -le 9; $d++) { $trans[$d] = 0 }
        
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $trans[$hist[$i+1].n[$pos]]++
            }
        }
        
        $best = $trans.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($predNum -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (transition matrix): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
