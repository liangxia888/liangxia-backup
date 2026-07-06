# 历史相似度预测 - 凉夏进化版5.0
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

Write-Output "=== HISTORICAL SIMILARITY PREDICTION ==="
Write-Output ""

# === 1. SIMILARITY METRICS ===
Write-Output "===== 1. SIMILARITY METRICS ====="
# Find historical periods similar to the current one
$last = $data[$total-1]
Write-Output "Current: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

# Define similarity metrics
function Get-Similarity($a, $b) {
    $score = 0
    
    # Exact match at each position
    for ($pos = 0; $pos -lt 3; $pos++) {
        if ($a.n[$pos] -eq $b.n[$pos]) { $score += 3 }
    }
    
    # Sum similarity
    $sumA = $a.n[0] + $a.n[1] + $a.n[2]
    $sumB = $b.n[0] + $b.n[1] + $b.n[2]
    $sumDiff = [math]::Abs($sumA - $sumB)
    if ($sumDiff -le 2) { $score += 2 }
    elseif ($sumDiff -le 5) { $score += 1 }
    
    # Span similarity
    $spanA = ($a.n | Measure-Object -Maximum).Maximum - ($a.n | Measure-Object -Minimum).Minimum
    $spanB = ($b.n | Measure-Object -Maximum).Maximum - ($b.n | Measure-Object -Minimum).Minimum
    if ($spanA -eq $spanB) { $score += 2 }
    elseif ([math]::Abs($spanA - $spanB) -le 1) { $score += 1 }
    
    # Odd/even similarity
    $oddA = ($a.n | Where-Object { $_ % 2 -eq 1 }).Count
    $oddB = ($b.n | Where-Object { $_ % 2 -eq 1 }).Count
    if ($oddA -eq $oddB) { $score += 1 }
    
    # Big/small similarity
    $bigA = ($a.n | Where-Object { $_ -ge 5 }).Count
    $bigB = ($b.n | Where-Object { $_ -ge 5 }).Count
    if ($bigA -eq $bigB) { $score += 1 }
    
    return $score
}

# Find top 10 most similar periods
$similarities = @()
for ($i = 0; $i -lt $total - 1; $i++) {
    $sim = Get-Similarity $last $data[$i]
    $similarities += @{
        index = $i
        period = $data[$i].period
        n = $data[$i].n
        similarity = $sim
        nextN = $data[$i+1].n
    }
}

$topSimilar = $similarities | Sort-Object { $_.similarity } -Descending | Select-Object -First 10
Write-Output "Top 10 most similar periods:"
foreach ($s in $topSimilar) {
    Write-Output ("  {0} = {1} {2} {3} (sim={4}) -> {4} {5} {6}" -f $s.period, $s.n[0], $s.n[1], $s.n[2], $s.similarity, $s.nextN[0], $s.nextN[1], $s.nextN[2])
}
Write-Output ""

# === 2. PREDICTION FROM SIMILAR PERIODS ===
Write-Output "===== 2. PREDICTION FROM SIMILAR PERIODS ====="
$posNames = @("Bai","Shi","Ge")
$predVotes = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $predVotes.Bai[$d] = 0
    $predVotes.Shi[$d] = 0
    $predVotes.Ge[$d] = 0
}

# Weight by similarity score
foreach ($s in $topSimilar) {
    $weight = $s.similarity
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $predVotes[$pn][$s.nextN[$pos]] += $weight
    }
}

Write-Output "Predictions from similar periods:"
foreach ($pn in $posNames) {
    $sorted = $predVotes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $topStr)
}
Write-Output ""

# === 3. BACKTEST WITH SIMILARITY ===
Write-Output "===== 3. BACKTEST WITH SIMILARITY ==="
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Find similar periods
    $sims = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        $sim = Get-Similarity $lastHist $hist[$i]
        $sims += @{
            index = $i
            similarity = $sim
            nextN = $hist[$i+1].n
        }
    }
    
    $topSims = $sims | Sort-Object { $_.similarity } -Descending | Select-Object -First 10
    
    # Predict based on similar periods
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
    
    foreach ($s in $topSims) {
        $weight = $s.similarity
        for ($pos = 0; $pos -lt 3; $pos++) {
            $pn = $posNames[$pos]
            $votes[$pn][$s.nextN[$pos]] += $weight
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
    Write-Output "Backtest (similarity): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 4. COMBINED PREDICTION ===
Write-Output "===== 4. COMBINED PREDICTION ====="
# Combine similarity prediction with voting system
Write-Output "Current prediction (2026151):"

# Get similarity prediction
$simVotes = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $simVotes.Bai[$d] = 0
    $simVotes.Shi[$d] = 0
    $simVotes.Ge[$d] = 0
}

foreach ($s in $topSimilar) {
    $weight = $s.similarity
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $simVotes[$pn][$s.nextN[$pos]] += $weight
    }
}

# Get voting system prediction (simplified)
$voteVotes = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $voteVotes.Bai[$d] = 0
    $voteVotes.Shi[$d] = 0
    $voteVotes.Ge[$d] = 0
}

# Add transition patterns
$transPattern = @{
    Bai = @{2=5; 4=2; 7=4; 8=5}
    Shi = @{2=7; 1=0; 8=1; 9=2}
    Ge = @{7=4; 6=0; 4=3; 3=2}
}

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    if ($transPattern[$pn].ContainsKey($digit)) {
        $voteVotes[$pn][$transPattern[$pn][$digit]] += 5
    }
}

# Add frequency-based prediction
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
                $voteVotes[$pn][$nextNum] += $t.Value
            }
        }
    }
}

# Combine both predictions
$combinedVotes = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $combinedVotes.Bai[$d] = $simVotes.Bai[$d] * 2 + $voteVotes.Bai[$d]
    $combinedVotes.Shi[$d] = $simVotes.Shi[$d] * 2 + $voteVotes.Shi[$d]
    $combinedVotes.Ge[$d] = $simVotes.Ge[$d] * 2 + $voteVotes.Ge[$d]
}

Write-Output "Combined predictions:"
foreach ($pn in $posNames) {
    $sorted = $combinedVotes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $topStr)
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiTop = $combinedVotes.Bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$shiTop = $combinedVotes.Shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$geTop = $combinedVotes.Ge.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3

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
