# 集成学习预测 - 凉夏进化版7.0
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

Write-Output "=== ENSEMBLE LEARNING PREDICTION ==="
Write-Output ""

# Define multiple prediction methods
function Get-MethodPrediction($hist, $histTotal, $lastHist, $method) {
    $pred = @{
        Bai = @{}
        Shi = @{}
        Ge = @{}
    }
    for ($d = 0; $d -le 9; $d++) {
        $pred.Bai[$d] = 0
        $pred.Shi[$d] = 0
        $pred.Ge[$d] = 0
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
                            $pred[$pn][$nextNum] += $t.Value
                        }
                    }
                }
            }
        }
        
        "trans" {
            # Transition pattern
            $transPattern = @{
                Bai = @{2=5; 4=2; 7=4; 8=5}
                Shi = @{2=7; 1=0; 8=1; 9=2}
                Ge = @{7=4; 6=0; 4=3; 3=2}
            }
            
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                if ($transPattern[$pn].ContainsKey($digit)) {
                    $pred[$pn][$transPattern[$pn][$digit]] += 5
                }
            }
        }
        
        "markov" {
            # Markov chain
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
                        $pred[$pn][$d] = [math]::Round($trans[$d] / $totalTrans * 100, 1)
                    }
                }
            }
        }
        
        "posfreq" {
            # Position frequency
            $posFreq = @{
                Bai = @{2=23; 4=20; 6=16; 5=16; 0=14}
                Shi = @{1=22; 8=18; 2=16; 6=15; 0=15}
                Ge = @{4=20; 2=19; 6=17; 0=16; 7=16}
            }
            
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                foreach ($d in $posFreq[$pn].Keys) {
                    $pred[$pn][$d] += [math]::Round($posFreq[$pn][$d] / 10)
                }
            }
        }
        
        "hot" {
            # Hot number transition
            $hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
            
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                $count = 0
                for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) {
                    if ($hist[$i].n[$pos] -eq $digit) { $count++ }
                }
                
                if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) {
                    $pred[$pn][$hotTrans[$digit]] += 5
                }
            }
        }
        
        "cold" {
            # Cold number comeback
            $coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
            
            for ($pos = 0; $pos -lt 3; $pos++) {
                $pn = $posNames[$pos]
                $digit = $lastHist.n[$pos]
                
                $lastSeen = -1
                for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) {
                    if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break }
                }
                $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
                
                if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) {
                    $pred[$pn][$coldTrans[$digit]] += 4
                }
            }
        }
    }
    
    return $pred
}

# Define methods
$methods = @("freq", "trans", "markov", "posfreq", "hot", "cold")

# Backtest each method individually
Write-Output "=== INDIVIDUAL METHOD BACKTEST ==="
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
        
        $pred = Get-MethodPrediction $hist $histTotal $lastHist $method
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $pn = $posNames[$pos]
            $best = $pred[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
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

# === ENSEMBLE PREDICTION ===
Write-Output "=== ENSEMBLE PREDICTION ==="
# Combine predictions from all methods
$correct = 0
$totalTests = 0

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Collect predictions from all methods
    $ensembleVotes = @{
        Bai = @{}
        Shi = @{}
        Ge = @{}
    }
    for ($d = 0; $d -le 9; $d++) {
        $ensembleVotes.Bai[$d] = 0
        $ensembleVotes.Shi[$d] = 0
        $ensembleVotes.Ge[$d] = 0
    }
    
    foreach ($method in $methods) {
        $pred = Get-MethodPrediction $hist $histTotal $lastHist $method
        $weight = $methodAccuracy[$method] / 10  # Weight by accuracy
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $pn = $posNames[$pos]
            foreach ($d in $pred[$pn].Keys) {
                $ensembleVotes[$pn][$d] += $pred[$pn][$d] * $weight
            }
        }
    }
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        $best = $ensembleVotes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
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

# Collect predictions from all methods
$ensembleVotes = @{
    Bai = @{}
    Shi = @{}
    Ge = @{}
}
for ($d = 0; $d -le 9; $d++) {
    $ensembleVotes.Bai[$d] = 0
    $ensembleVotes.Shi[$d] = 0
    $ensembleVotes.Ge[$d] = 0
}

foreach ($method in $methods) {
    $pred = Get-MethodPrediction $data $total $last $method
    $weight = $methodAccuracy[$method] / 10
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        $pn = $posNames[$pos]
        foreach ($d in $pred[$pn].Keys) {
            $ensembleVotes[$pn][$d] += $pred[$pn][$d] * $weight
        }
    }
}

Write-Output ""
Write-Output "Ensemble predictions:"
foreach ($pn in $posNames) {
    $sorted = $ensembleVotes[$pn].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topStr = ($sorted | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $pn, $topStr)
}

# Generate top 5 combinations
Write-Output ""
Write-Output "Top 5 combinations:"
$baiTop = $ensembleVotes.Bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$shiTop = $ensembleVotes.Shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
$geTop = $ensembleVotes.Ge.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3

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
