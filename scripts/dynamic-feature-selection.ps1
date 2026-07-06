# Dynamic Feature Selection - 凉夏进化版35.0
# Dynamically select best features based on recent performance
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

Write-Output "=== DYNAMIC FEATURE SELECTION ==="
Write-Output ""

# Define individual feature prediction functions
function Get-Freq-Only($hist, $histTotal, $pos) {
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    $distSeq = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $digit) { $distSeq += ($hist[$i+1].n[$pos] - $digit) }
    }
    if ($distSeq.Count -ge 3) {
        $freq = @{}
        foreach ($d in $distSeq) { if (-not $freq.ContainsKey($d)) { $freq[$d] = 0 }; $freq[$d]++ }
        foreach ($d in $freq.Keys) {
            $nn = $digit + $d
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] }
        }
    }
    return $scores
}

function Get-Trans-Only($hist, $histTotal, $pos) {
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] = 5 }
    return $scores
}

function Get-Hot-Only($hist, $histTotal, $pos) {
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] = 5 }
    return $scores
}

function Get-Cold-Only($hist, $histTotal, $pos) {
    $digit = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] = 4 }
    return $scores
}

function Get-PosFreq-Only($hist, $histTotal, $pos) {
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] = $posFreq[$pos][$d] / 10 }
    return $scores
}

function Get-Markov-Only($hist, $histTotal, $pos) {
    $cur = $hist[$histTotal-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[$pos] -eq $cur) { $scores[$hist[$i+1].n[$pos]]++ }
    }
    $s = 0; foreach ($v in $scores.Values) { $s += $v }
    if ($s -gt 0) { for ($d = 0; $d -le 9; $d++) { $scores[$d] /= $s } }
    return $scores
}

# Dynamic feature selection: for each test point, select the best feature based on recent performance
Write-Output "Testing dynamic feature selection..."

$minTrain = 50
$windowSize = 20  # Use last 20 periods to evaluate feature performance

$correct = 0; $t = 0

for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        # Evaluate each feature's recent performance
        $featurePerformance = @{}
        $featureFunctions = @(
            @{name="Freq"; func={param($h,$ht,$p) Get-Freq-Only $h $ht $p}},
            @{name="Trans"; func={param($h,$ht,$p) Get-Trans-Only $h $ht $p}},
            @{name="Hot"; func={param($h,$ht,$p) Get-Hot-Only $h $ht $p}},
            @{name="Cold"; func={param($h,$ht,$p) Get-Cold-Only $h $ht $p}},
            @{name="PosFreq"; func={param($h,$ht,$p) Get-PosFreq-Only $h $ht $p}},
            @{name="Markov"; func={param($h,$ht,$p) Get-Markov-Only $h $ht $p}}
        )
        
        foreach ($feature in $featureFunctions) {
            $wCorrect = 0; $wTotal = 0
            $windowStart = [math]::Max(0, $testIdx - $windowSize)
            
            for ($i = $windowStart; $i -lt $testIdx; $i++) {
                $wHist = $data[0..$i]
                $wHt = $wHist.Count
                $wActual = $data[$i + 1]
                $scores = & $feature.func $wHist $wHt $pos
                $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
                $wTotal++
                if ($best.Key -eq $wActual.n[$pos]) { $wCorrect++ }
            }
            
            $featurePerformance[$feature.name] = if ($wTotal -gt 0) { $wCorrect / $wTotal } else { 0 }
        }
        
        # Select best feature
        $bestFeature = $featurePerformance.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        
        # Get prediction from best feature
        $bestFunc = ($featureFunctions | Where-Object { $_.name -eq $bestFeature.Key }).func
        $scores = & $bestFunc $hist $ht $pos
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        
        $t++
        if ($best.Key -eq $actual.n[$pos]) { $correct++ }
    }
}

$accuracy = if ($t -gt 0) { $correct / $t * 100 } else { 0 }
Write-Output "Dynamic feature selection: $correct / $t = $([math]::Round($accuracy,1))%"

Write-Output ""

# Test with different window sizes
Write-Output "Testing different window sizes..."
$windows = @(5, 10, 15, 20, 25, 30)

foreach ($window in $windows) {
    $correct = 0; $t = 0
    
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $ht = $hist.Count
        $actual = $data[$testIdx + 1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $featurePerformance = @{}
            $featureFunctions = @(
                @{name="Freq"; func={param($h,$ht,$p) Get-Freq-Only $h $ht $p}},
                @{name="Trans"; func={param($h,$ht,$p) Get-Trans-Only $h $ht $p}},
                @{name="Hot"; func={param($h,$ht,$p) Get-Hot-Only $h $ht $p}},
                @{name="Cold"; func={param($h,$ht,$p) Get-Cold-Only $h $ht $p}},
                @{name="PosFreq"; func={param($h,$ht,$p) Get-PosFreq-Only $h $ht $p}},
                @{name="Markov"; func={param($h,$ht,$p) Get-Markov-Only $h $ht $p}}
            )
            
            foreach ($feature in $featureFunctions) {
                $wCorrect = 0; $wTotal = 0
                $windowStart = [math]::Max(0, $testIdx - $window)
                
                for ($i = $windowStart; $i -lt $testIdx; $i++) {
                    $wHist = $data[0..$i]
                    $wHt = $wHist.Count
                    $wActual = $data[$i + 1]
                    $scores = & $feature.func $wHist $wHt $pos
                    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
                    $wTotal++
                    if ($best.Key -eq $wActual.n[$pos]) { $wCorrect++ }
                }
                
                $featurePerformance[$feature.name] = if ($wTotal -gt 0) { $wCorrect / $wTotal } else { 0 }
            }
            
            $bestFeature = $featurePerformance.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
            $bestFunc = ($featureFunctions | Where-Object { $_.name -eq $bestFeature.Key }).func
            $scores = & $bestFunc $hist $ht $pos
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
$gaCorrect = 0; $gaT = 0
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
