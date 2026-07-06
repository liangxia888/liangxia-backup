# Multi-Period History Analysis - 凉夏进化版36.0
# Use more historical periods for pattern matching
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

Write-Output "=== MULTI-PERIOD HISTORY ANALYSIS ==="
Write-Output ""

# Test using different amounts of history
Write-Output "Testing different history lengths..."

$historyLengths = @(3, 5, 7, 10, 15, 20, 30, 50)

foreach ($histLen in $historyLengths) {
    $correct = 0; $t = 0; $minTrain = $histLen + 10
    
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $actual = $data[$testIdx + 1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            # Use last $histLen periods to predict
            $scores = @{}
            for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
            
            # Count frequency of each digit in last $histLen periods
            $startIdx = [math]::Max(0, $testIdx - $histLen + 1)
            for ($i = $startIdx; $i -le $testIdx; $i++) {
                $scores[$data[$i].n[$pos]]++
            }
            
            # Normalize
            $s = 0; foreach ($v in $scores.Values) { $s += $v }
            if ($s -gt 0) { for ($d = 0; $d -le 9; $d++) { $scores[$d] /= $s } }
            
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $t++
            if ($best.Key -eq $actual.n[$pos]) { $correct++ }
        }
    }
    
    $accuracy = if ($t -gt 0) { $correct / $t * 100 } else { 0 }
    Write-Output "  History=${histLen}: $correct / $t = $([math]::Round($accuracy,1))%"
}

Write-Output ""

# Test using weighted recent history (exponential decay)
Write-Output "Testing exponential decay weighting..."

$decayFactors = @(0.5, 0.7, 0.8, 0.9, 0.95, 0.99)

foreach ($decay in $decayFactors) {
    $correct = 0; $t = 0; $minTrain = 20
    
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $actual = $data[$testIdx + 1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $scores = @{}
            for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
            
            # Weight recent periods more heavily
            for ($i = 0; $i -le $testIdx; $i++) {
                $age = $testIdx - $i
                $weight = [math]::Pow($decay, $age)
                $scores[$data[$i].n[$pos]] += $weight
            }
            
            # Normalize
            $s = 0; foreach ($v in $scores.Values) { $s += $v }
            if ($s -gt 0) { for ($d = 0; $d -le 9; $d++) { $scores[$d] /= $s } }
            
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $t++
            if ($best.Key -eq $actual.n[$pos]) { $correct++ }
        }
    }
    
    $accuracy = if ($t -gt 0) { $correct / $t * 100 } else { 0 }
    Write-Output "  Decay=${decay}: $correct / $t = $([math]::Round($accuracy,1))%"
}

Write-Output ""

# Test using sliding window with different window sizes
Write-Output "Testing sliding window..."

$windowSizes = @(5, 10, 15, 20, 30, 50)

foreach ($window in $windowSizes) {
    $correct = 0; $t = 0; $minTrain = $window + 10
    
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $actual = $data[$testIdx + 1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $scores = @{}
            for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
            
            # Use only last $window periods
            $startIdx = [math]::Max(0, $testIdx - $window + 1)
            for ($i = $startIdx; $i -le $testIdx; $i++) {
                $scores[$data[$i].n[$pos]]++
            }
            
            # Normalize
            $s = 0; foreach ($v in $scores.Values) { $s += $v }
            if ($s -gt 0) { for ($d = 0; $d -le 9; $d++) { $scores[$d] /= $s } }
            
            $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $t++
            if ($best.Key -eq $actual.n[$pos]) { $correct++ }
        }
    }
    
    $accuracy = if ($t -gt 0) { $correct / $t * 100 } else { 0 }
    Write-Output "  Window=${window}: $correct / $t = $([math]::Round($accuracy,1))%"
}

Write-Output ""

# GA optimized (for comparison)
Write-Output "GA optimized (for comparison):"
$gaCorrect = 0; $gaT = 0; $minTrain = 50
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    for ($pos = 0; $pos -lt 3; $pos++) {
        $weights = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
        if ($pos -eq 1) { $weights = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9} }
        if ($pos -eq 2) { $weights = @{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63} }
        
        $scores = @{}
        for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
        
        $digit = $hist[$ht-1].n[$pos]
        $distSeq = @()
        for ($i = 0; $i -lt $ht - 1; $i++) {
            if ($hist[$i].n[$pos] -eq $digit) { $distSeq += ($hist[$i+1].n[$pos] - $digit) }
        }
        if ($distSeq.Count -ge 3) {
            $freq = @{}
            foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
            foreach ($d in $freq.Keys) {
                $nn = $digit + $d
                if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] * $weights.freq }
            }
        }
        
        $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
        if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $weights.trans }
        
        $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
        $count = 0
        for ($i = [math]::Max(0, $ht-5); $i -lt $ht; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
        if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }
        
        $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
        $lastSeen = -1
        for ($i = $ht-2; $i -ge [math]::Max(0, $ht-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
        $gap = if ($lastSeen -ge 0) { $ht - 1 - $lastSeen } else { 20 }
        if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }
        
        $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
        foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $weights.posfreq }
        
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        $gaT++
        if ($best.Key -eq $actual.n[$pos]) { $gaCorrect++ }
    }
}

$gaAccuracy = if ($gaT -gt 0) { $gaCorrect / $gaT * 100 } else { 0 }
Write-Output "  GA optimized: $gaCorrect / $gaT = $([math]::Round($gaAccuracy,1))%"
