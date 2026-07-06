# 超级集成学习预测 - 凉夏进化版11.0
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

$posNames = @("Bai","Shi","Ge")

Write-Output "=== SUPER ENSEMBLE LEARNING ==="
Write-Output ""

# Define all prediction methods
$methods = @{}

# Method 1: Frequency-based
$methods["freq"] = {
    param($hist, $histTotal, $lastHist, $pos)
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
        $top = $freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        return ($digit + $top.Key)
    }
    return $digit
}

# Method 2: Transition pattern
$methods["trans"] = {
    param($hist, $histTotal, $lastHist, $pos)
    $transPattern = @{
        0 = @{2=5; 4=2; 7=4; 8=5}
        1 = @{2=7; 1=0; 8=1; 9=2}
        2 = @{7=4; 6=0; 4=3; 3=2}
    }
    $digit = $lastHist.n[$pos]
    if ($transPattern[$pos].ContainsKey($digit)) {
        return $transPattern[$pos][$digit]
    }
    return $digit
}

# Method 3: Markov chain
$methods["markov"] = {
    param($hist, $histTotal, $lastHist, $pos)
    $digit = $lastHist.n[$pos]
    $trans = @{}
    for ($d = 0; $d -le 9; $d++) { $trans[$d] = 0 }
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) {
            $trans[$hist[$i+1].n[$pos]]++
        }
    }
    $best = $trans.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    return $best.Key
}

# Method 4: Hot number transition
$methods["hot"] = {
    param($hist, $histTotal, $lastHist, $pos)
    $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
    $digit = $lastHist.n[$pos]
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) { $count++ }
    }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
        return $hotTrans[$digit]
    }
    return $digit
}

# Method 5: Cold number comeback
$methods["cold"] = {
    param($hist, $histTotal, $lastHist, $pos)
    $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
    $digit = $lastHist.n[$pos]
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
        if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
    }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
        return $coldTrans[$digit]
    }
    return $digit
}

# Method 6: Position frequency
$methods["posfreq"] = {
    param($hist, $histTotal, $lastHist, $pos)
    $posFreq = @{
        0 = @{2=23; 4=20; 6=16; 5=16; 0=14}
        1 = @{1=22; 8=18; 2=16; 6=15; 0=15}
        2 = @{4=20; 2=19; 6=17; 0=16; 7=16}
    }
    $best = $posFreq[$pos].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    return $best.Key
}

# Method 7: Pattern recognition
$methods["pattern"] = {
    param($hist, $histTotal, $lastHist, $pos)
    $digit = $lastHist.n[$pos]
    $trans = @{}
    for ($d = 0; $d -le 9; $d++) { $trans[$d] = 0 }
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) {
            $trans[$hist[$i+1].n[$pos]]++
        }
    }
    $best = $trans.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    return $best.Key
}

# Backtest each method
Write-Output "=== INDIVIDUAL METHOD BACKTEST ==="
$methodAccuracy = @{}
$minHistory = 50

foreach ($methodName in $methods.Keys) {
    $correct = 0
    $totalTests = 0
    
    for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $actual = $data[$testIdx + 1]
        $histTotal = $hist.Count
        $lastHist = $hist[$histTotal-1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $predNum = & $methods[$methodName] $hist $histTotal $lastHist $pos
            $actualNum = $actual.n[$pos]
            
            $totalTests++
            if ($predNum -eq $actualNum) {
                $correct++
            }
        }
    }
    
    if ($totalTests -gt 0) {
        $accuracy = [math]::Round($correct/$totalTests*100, 1)
        $methodAccuracy[$methodName] = $accuracy
        Write-Output ("  {0}: {1}%" -f $methodName, $accuracy)
    }
}
Write-Output ""

# === ENSEMBLE PREDICTION ===
Write-Output "=== ENSEMBLE PREDICTION ==="
# Combine predictions from all methods with weights
$correct = 0
$totalTests = 0

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $votes = @{}
        for ($d = 0; $d -le 9; $d++) { $votes[$d] = 0 }
        
        foreach ($methodName in $methods.Keys) {
            $predNum = & $methods[$methodName] $hist $histTotal $lastHist $pos
            $weight = $methodAccuracy[$methodName] / 10
            $votes[$predNum] += $weight
        }
        
        $best = $votes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($predNum -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Ensemble backtest: $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# Current prediction
Write-Output "===== CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Ensemble predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $votes = @{}
    for ($d = 0; $d -le 9; $d++) { $votes[$d] = 0 }
    
    foreach ($methodName in $methods.Keys) {
        $predNum = & $methods[$methodName] $data $total $last $pos
        $weight = $methodAccuracy[$methodName] / 10
        $votes[$predNum] += $weight
    }
    
    $sorted = $votes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $posNames[$pos], $topStr)
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiVotes = @{}
$shiVotes = @{}
$geVotes = @{}
for ($d = 0; $d -le 9; $d++) { $baiVotes[$d] = 0; $shiVotes[$d] = 0; $geVotes[$d] = 0 }

foreach ($methodName in $methods.Keys) {
    $baiPred = & $methods[$methodName] $data $total $last 0
    $shiPred = & $methods[$methodName] $data $total $last 1
    $gePred = & $methods[$methodName] $data $total $last 2
    
    $weight = $methodAccuracy[$methodName] / 10
    $baiVotes[$baiPred] += $weight
    $shiVotes[$shiPred] += $weight
    $geVotes[$gePred] += $weight
}

$baiTop = $baiVotes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$shiTop = $shiVotes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$geTop = $geVotes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3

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
