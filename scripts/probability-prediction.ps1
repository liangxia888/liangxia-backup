# 概率分布预测 - 凉夏进化版6.0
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

Write-Output "=== PROBABILITY DISTRIBUTION PREDICTION ==="
Write-Output ""

# === 1. CONDITIONAL PROBABILITY ===
Write-Output "===== 1. CONDITIONAL PROBABILITY ====="
# P(next digit | current digit) for each position
$posNames = @("Bai","Shi","Ge")

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn conditional probability:"
    
    # Build conditional probability table
    $condProb = @{}
    for ($d1 = 0; $d1 -le 9; $d1++) {
        $condProb[$d1] = @{}
        for ($d2 = 0; $d2 -le 9; $d2++) {
            $condProb[$d1][$d2] = 0
        }
        $totalD1 = 0
        
        for ($i = 0; $i -lt $total - 1; $i++) {
            if ($data[$i].n[$pos] -eq $d1) {
                $condProb[$d1][$data[$i+1].n[$pos]]++
                $totalD1++
            }
        }
        
        # Normalize
        if ($totalD1 -gt 0) {
            for ($d2 = 0; $d2 -le 9; $d2++) {
                $condProb[$d1][$d2] = [math]::Round($condProb[$d1][$d2] / $totalD1 * 100, 1)
            }
        }
    }
    
    # Show top conditional probabilities for current digit
    $last = $data[$total-1]
    $currentDigit = $last.n[$pos]
    $sorted = $condProb[$currentDigit].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
    $probStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)%" }) -join ", "
    Write-Output ("  Current={0} -> {1}" -f $currentDigit, $probStr)
}
Write-Output ""

# === 2. JOINT PROBABILITY ===
Write-Output "===== 2. JOINT PROBABILITY ====="
# P(Bai=X, Shi=Y, Ge=Z) - overall distribution
$jointProb = @{}
for ($i = 0; $i -lt $total; $i++) {
    $key = "$($data[$i].n[0])$($data[$i].n[1])$($data[$i].n[2])"
    if (-not $jointProb.ContainsKey($key)) { $jointProb[$key] = 0 }
    $jointProb[$key]++
}

$topJoint = $jointProb.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
Write-Output "Top 10 most common combinations:"
foreach ($j in $topJoint) {
    $pct = [math]::Round($j.Value / $total * 100, 1)
    Write-Output "  $($j.Key): $($j.Value)x ($pct%)"
}
Write-Output ""

# === 3. MARKOV CHAIN PREDICTION ===
Write-Output "===== 3. MARKOV CHAIN PREDICTION ==="
# Use Markov chain to predict next period
$last = $data[$total-1]
Write-Output "Current: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

# Build transition matrix for each position
$markovPred = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $markovPred.Bai[$d] = 0
    $markovPred.Shi[$d] = 0
    $markovPred.Ge[$d] = 0
}

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $digit = $last.n[$pos]
    
    $trans = @{}
    for ($d = 0; $d -le 9; $d++) { $trans[$d] = 0 }
    $totalTrans = 0
    
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $trans[$data[$i+1].n[$pos]]++
            $totalTrans++
        }
    }
    
    if ($totalTrans -gt 0) {
        for ($d = 0; $d -le 9; $d++) {
            $markovPred[$pn][$d] = [math]::Round($trans[$d] / $totalTrans * 100, 1)
        }
    }
}

Write-Output "Markov chain predictions:"
foreach ($pn in $posNames) {
    $sorted = $markovPred[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $probStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)%" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $probStr)
}
Write-Output ""

# === 4. BAYESIAN PREDICTION ===
Write-Output "===== 4. BAYESIAN PREDICTION ==="
# Use Bayesian inference to update predictions
# Prior: overall digit frequency
# Likelihood: conditional probability given current digit
# Posterior: updated prediction

$prior = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $prior.Bai[$d] = 0
    $prior.Shi[$d] = 0
    $prior.Ge[$d] = 0
}

# Calculate prior probabilities
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    for ($i = 0; $i -lt $total; $i++) {
        $prior[$pn][$data[$i].n[$pos]]++
    }
    for ($d = 0; $d -le 9; $d++) {
        $prior[$pn][$d] = [math]::Round($prior[$pn][$d] / $total * 100, 1)
    }
}

Write-Output "Prior probabilities (overall frequency):"
foreach ($pn in $posNames) {
    $sorted = $prior[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $probStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)%" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $probStr)
}
Write-Output ""

# Bayesian update using Markov predictions
$bayesianPred = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $bayesianPred.Bai[$d] = [math]::Round($prior.Bai[$d] * $markovPred.Bai[$d] / 100, 2)
    $bayesianPred.Shi[$d] = [math]::Round($prior.Shi[$d] * $markovPred.Shi[$d] / 100, 2)
    $bayesianPred.Ge[$d] = [math]::Round($prior.Ge[$d] * $markovPred.Ge[$d] / 100, 2)
}

Write-Output "Bayesian predictions (prior * likelihood):"
foreach ($pn in $posNames) {
    $sorted = $bayesianPred[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $probStr = ($sorted | ForEach-Object { "$($_.Key):$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $probStr)
}
Write-Output ""

# === 5. BACKTEST WITH BAYESIAN ===
Write-Output "===== 5. BACKTEST WITH BAYESIAN ==="
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Build Markov predictions
    $markov = @{
        Bai = @{}
        Shi = @{}
        Ge = @{}
    }
    for ($d = 0; $d -le 9; $d++) {
        $markov.Bai[$d] = 0
        $markov.Shi[$d] = 0
        $markov.Ge[$d] = 0
    }
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $digit = $lastHist.n[$pos]
        
        $trans = @{}
        for ($d = 0; $d -le 9; $d++) { $trans[$d] = 0 }
        $totalTrans = 0
        
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $trans[$hist[$i+1].n[$pos]]++
                $totalTrans++
            }
        }
        
        if ($totalTrans -gt 0) {
            for ($d = 0; $d -le 9; $d++) {
                $markov[$pn][$d] = [math]::Round($trans[$d] / $totalTrans * 100, 1)
            }
        }
    }
    
    # Build prior probabilities
    $prior = @{
        Bai = @{}
        Shi = @{}
        Ge = @{}
    }
    for ($d = 0; $d -le 9; $d++) {
        $prior.Bai[$d] = 0
        $prior.Shi[$d] = 0
        $prior.Ge[$d] = 0
    }
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        for ($i = 0; $i -lt $histTotal; $i++) {
            $prior[$pn][$hist[$i].n[$pos]]++
        }
        for ($d = 0; $d -le 9; $d++) {
            $prior[$pn][$d] = [math]::Round($prior[$pn][$d] / $histTotal * 100, 1)
        }
    }
    
    # Bayesian update
    $bayesian = @{
        Bai = @{}
        Shi = @{}
        Ge = @{}
    }
    for ($d = 0; $d -le 9; $d++) {
        $bayesian.Bai[$d] = [math]::Round($prior.Bai[$d] * $markov.Bai[$d] / 100, 2)
        $bayesian.Shi[$d] = [math]::Round($prior.Shi[$d] * $markov.Shi[$d] / 100, 2)
        $bayesian.Ge[$d] = [math]::Round($prior.Ge[$d] * $markov.Ge[$d] / 100, 2)
    }
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $best = $bayesian[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($predNum -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (Bayesian): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
