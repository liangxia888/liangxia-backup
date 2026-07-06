# 终极优化v2 - 凉夏进化版16.0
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

Write-Output "=== ULTIMATE OPTIMIZATION V2 ==="
Write-Output ""

# === 1. DYNAMIC WEIGHT OPTIMIZATION ===
Write-Output "===== 1. DYNAMIC WEIGHT OPTIMIZATION ==="
# Optimize weights based on recent performance

$windowSize = 30  # Use last 30 periods for optimization
$posWeights = @{}

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "Optimizing $pn with dynamic window..."
    
    # Define fitness function
    function Get-DynamicFitness($weights, $pos, $startIdx, $endIdx) {
        $correct = 0
        $totalTests = 0
        
        for ($testIdx = $startIdx; $testIdx -lt $endIdx; $testIdx++) {
            $hist = $data[0..$testIdx]
            $actual = $data[$testIdx + 1]
            $histTotal = $hist.Count
            $lastHist = $hist[$histTotal-1]
            
            $digit = $lastHist.n[$pos]
            
            # Calculate prediction using weights
            $scores = @{}
            for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
            
            # Frequency score
            $distSeq = @()
            for ($i = 0; $i -lt $histTotal - 1; $i++) {
                if ($hist[$i].n[$pos] -eq $digit) {
                    $distSeq += ($hist[$i+1].n[$pos] - $digit)
                }
            }
            if ($distSeq.Count -ge 3) {
                $freq = @{}
                foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
                foreach ($d in $freq.Keys) {
                    $nextNum = $digit + $d
                    if ($nextNum -ge 0 -and $nextNum -le 9) {
                        $scores[$nextNum] += $freq[$d] * $weights.freq
                    }
                }
            }
            
            # Transition score
            $transPattern = @{
                0 = @{2=5; 4=2; 7=4; 8=5}
                1 = @{2=7; 1=0; 8=1; 9=2}
                2 = @{7=4; 6=0; 4=3; 3=2}
            }
            if ($transPattern[$pos].ContainsKey($digit)) {
                $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans
            }
            
            # Hot number score
            $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
            $count = 0
            for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) {
                if ($hist[$i].n[$pos] -eq $digit) { $count++ }
            }
            if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
                $scores[$hotTrans[$digit]] += 5 * $weights.hot
            }
            
            # Cold number score
            $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
            $lastSeen = -1
            for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
                if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
            }
            $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
            if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
                $scores[$coldTrans[$digit]] += 4 * $weights.cold
            }
            
            # Position frequency score
            $posFreq = @{
                0 = @{2=23; 4=20; 6=16; 5=16; 0=14}
                1 = @{1=22; 8=18; 2=16; 6=15; 0=15}
                2 = @{4=20; 2=19; 6=17; 0=16; 7=16}
            }
            foreach ($d in $posFreq[$pos].Keys) {
                $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq
            }
            
            # Get best prediction
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $predNum = $best.Key
            
            $totalTests++
            if ($predNum -eq $actual.n[$pos]) {
                $correct++
            }
        }
        
        if ($totalTests -gt 0) {
            return [math]::Round($correct/$totalTests*100, 1)
        }
        return 0
    }
    
    # Genetic algorithm for this position
    $populationSize = 20
    $generations = 5
    $mutationRate = 0.1
    
    $population = @()
    for ($i = 0; $i -lt $populationSize; $i++) {
        $weights = @{
            freq = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            trans = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            hot = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            cold = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            posfreq = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
        }
        $population += $weights
    }
    
    $bestFitness = 0
    $bestWeights = $null
    
    for ($gen = 0; $gen -lt $generations; $gen++) {
        # Evaluate fitness
        $fitnessScores = @()
        foreach ($weights in $population) {
            $fitness = Get-DynamicFitness $weights $pos ($total - $windowSize) ($total - 1)
            $fitnessScores += @{
                weights = $weights
                fitness = $fitness
            }
        }
        
        # Sort by fitness
        $fitnessScores = $fitnessScores | Sort-Object { $_.fitness } -Descending
        
        # Update best
        if ($fitnessScores[0].fitness -gt $bestFitness) {
            $bestFitness = $fitnessScores[0].fitness
            $bestWeights = $fitnessScores[0].weights
        }
        
        # Selection (top 50%)
        $selected = $fitnessScores[0..([math]::Floor($populationSize / 2) - 1)]
        
        # Crossover and mutation
        $newPopulation = @()
        for ($i = 0; $i -lt $populationSize; $i++) {
            $parent1 = $selected[(Get-Random -Minimum 0 -Maximum $selected.Count)].weights
            $parent2 = $selected[(Get-Random -Minimum 0 -Maximum $selected.Count)].weights
            
            $child = @{
                freq = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $parent1.freq } else { $parent2.freq }
                trans = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $parent1.trans } else { $parent2.trans }
                hot = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $parent1.hot } else { $parent2.hot }
                cold = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $parent1.cold } else { $parent2.cold }
                posfreq = if ((Get-Random -Minimum 0 -Maximum 2) -eq 0) { $parent1.posfreq } else { $parent2.posfreq }
            }
            
            # Mutation
            if ((Get-Random -Minimum 0 -Maximum 100) / 100 -lt $mutationRate) {
                $child.freq = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            }
            if ((Get-Random -Minimum 0 -Maximum 100) / 100 -lt $mutationRate) {
                $child.trans = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            }
            if ((Get-Random -Minimum 0 -Maximum 100) / 100 -lt $mutationRate) {
                $child.hot = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            }
            if ((Get-Random -Minimum 0 -Maximum 100) / 100 -lt $mutationRate) {
                $child.cold = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            }
            if ((Get-Random -Minimum 0 -Maximum 100) / 100 -lt $mutationRate) {
                $child.posfreq = [math]::Round((Get-Random -Minimum 0 -Maximum 100) / 100, 2)
            }
            
            $newPopulation += $child
        }
        
        $population = $newPopulation
    }
    
    $posWeights[$pn] = $bestWeights
    Write-Output ("  Best fitness: {0}%" -f $bestFitness)
    Write-Output ("  Best weights: freq={0}, trans={1}, hot={2}, cold={3}, posfreq={4}" -f $bestWeights.freq, $bestWeights.trans, $bestWeights.hot, $bestWeights.cold, $bestWeights.posfreq)
}
Write-Output ""

# === 2. BACKTEST WITH DYNAMIC WEIGHTS ===
Write-Output "===== 2. BACKTEST WITH DYNAMIC WEIGHTS ==="
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $weights = $posWeights[$pn]
        $digit = $lastHist.n[$pos]
        
        # Calculate prediction using dynamic weights
        $scores = @{}
        for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
        
        # Frequency score
        $distSeq = @()
        for ($i = 0; $i -lt $histTotal - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) {
                $distSeq += ($hist[$i+1].n[$pos] - $digit)
            }
        }
        if ($distSeq.Count -ge 3) {
            $freq = @{}
            foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
            foreach ($d in $freq.Keys) {
                $nextNum = $digit + $d
                if ($nextNum -ge 0 -and $nextNum -le 9) {
                    $scores[$nextNum] += $freq[$d] * $weights.freq
                }
            }
        }
        
        # Transition score
        $transPattern = @{
            0 = @{2=5; 4=2; 7=4; 8=5}
            1 = @{2=7; 1=0; 8=1; 9=2}
            2 = @{7=4; 6=0; 4=3; 3=2}
        }
        if ($transPattern[$pos].ContainsKey($digit)) {
            $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans
        }
        
        # Hot number score
        $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
        $count = 0
        for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) { $count++ }
        }
        if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
            $scores[$hotTrans[$digit]] += 5 * $weights.hot
        }
        
        # Cold number score
        $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
        $lastSeen = -1
        for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
            if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
        }
        $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
        if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
            $scores[$coldTrans[$digit]] += 4 * $weights.cold
        }
        
        # Position frequency score
        $posFreq = @{
            0 = @{2=23; 4=20; 6=16; 5=16; 0=14}
            1 = @{1=22; 8=18; 2=16; 6=15; 0=15}
            2 = @{4=20; 2=19; 6=17; 0=16; 7=16}
        }
        foreach ($d in $posFreq[$pos].Keys) {
            $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq
        }
        
        # Get best prediction
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $predNum = $best.Key
        
        $totalTests++
        if ($predNum -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (dynamic weights): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 3. CURRENT PREDICTION ===
Write-Output "===== 3. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Dynamic predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $weights = $posWeights[$pn]
    $digit = $last.n[$pos]
    
    # Calculate prediction using dynamic weights
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    
    # Frequency score
    $distSeq = @()
    for ($i = 0; $i -lt $total - 1; $i++) {
        if ($data[$i].n[$pos] -eq $digit) {
            $distSeq += ($data[$i+1].n[$pos] - $digit)
        }
    }
    if ($distSeq.Count -ge 3) {
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        foreach ($d in $freq.Keys) {
            $nextNum = $digit + $d
            if ($nextNum -ge 0 -and $nextNum -le 9) {
                $scores[$nextNum] += $freq[$d] * $weights.freq
            }
        }
    }
    
    # Transition score
    $transPattern = @{
        0 = @{2=5; 4=2; 7=4; 8=5}
        1 = @{2=7; 1=0; 8=1; 9=2}
        2 = @{7=4; 6=0; 4=3; 3=2}
    }
    if ($transPattern[$pos].ContainsKey($digit)) {
        $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans
    }
    
    # Hot number score
    $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
    $count = 0
    for ($i = [math]::Max(0, $total-5); $i -lt $total; $i++) {
        if ($data[$i].n[$pos] -eq $digit) { $count++ }
    }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
        $scores[$hotTrans[$digit]] += 5 * $weights.hot
    }
    
    # Cold number score
    $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
    $lastSeen = -1
    for ($i = $total-2; $i -ge [math]::Max(0, $total-20); $i--) {
        if ($data[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
    }
    $gap = if ($lastSeen -ge 0) { $total - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
        $scores[$coldTrans[$digit]] += 4 * $weights.cold
    }
    
    # Position frequency score
    $posFreq = @{
        0 = @{2=23; 4=20; 6=16; 5=16; 0=14}
        1 = @{1=22; 8=18; 2=16; 6=15; 0=15}
        2 = @{4=20; 2=19; 6=17; 0=16; 7=16}
    }
    foreach ($d in $posFreq[$pos].Keys) {
        $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq
    }
    
    # Get top 3 predictions
    $sorted = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $topStr)
}
