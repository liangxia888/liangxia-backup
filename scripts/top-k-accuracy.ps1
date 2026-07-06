# Top-K Accuracy - What matters for Group 6 betting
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

# GA optimized prediction
function Get-GA-Scores($hist, $ht, $pos) {
    $weights = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    if ($pos -eq 1) { $weights = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9} }
    if ($pos -eq 2) { $weights = @{freq=0.05; trans=0.3; hot=0.54; cold=0.19; posfreq=0.63} }
    $digit = $hist[$ht-1].n[$pos]
    $scores = @{}
    for ($d = 0; $d -le 9; $d++) { $scores[$d] = 0 }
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
    return $scores
}

Write-Output "=== TOP-K ACCURACY (OOS) ==="
Write-Output ""

# Top-1, Top-2, Top-3 accuracy per position
for ($k = 1; $k -le 5; $k++) {
    $posCorrect = @(0,0,0)
    $totalTests = 0
    $minTrain = 50
    
    for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
        $hist = $data[0..$testIdx]
        $ht = $hist.Count
        $actual = $data[$testIdx + 1]
        
        for ($pos = 0; $pos -lt 3; $pos++) {
            $scores = Get-GA-Scores $hist $ht $pos
            $topK = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $k
            $topDigits = $topK | ForEach-Object { $_.Key }
            
            $totalTests++
            if ($actual.n[$pos] -in $topDigits) { $posCorrect[$pos]++ }
        }
    }
    
    Write-Output "Top-$k accuracy:"
    Write-Output "  Bai: $($posCorrect[0]) / $($totalTests/3) = $([math]::Round($posCorrect[0]/($totalTests/3)*100,1))%"
    Write-Output "  Shi: $($posCorrect[1]) / $($totalTests/3) = $([math]::Round($posCorrect[1]/($totalTests/3)*100,1))%"
    Write-Output "  Ge:  $($posCorrect[2]) / $($totalTests/3) = $([math]::Round($posCorrect[2]/($totalTests/3)*100,1))%"
    $overall = ($posCorrect[0]+$posCorrect[1]+$posCorrect[2])/$totalTests*100
    Write-Output "  Overall: $([math]::Round($overall,1))%"
    Write-Output ""
}

# How often ALL 3 positions are correct (straight hit)
Write-Output "=== STRAIGHT HIT RATE ==="
$straightCorrect = 0; $totalTests = 0; $minTrain = 50
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    $allCorrect = $true
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-GA-Scores $hist $ht $pos
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        if ($best.Key -ne $actual.n[$pos]) { $allCorrect = $false }
    }
    $totalTests++
    if ($allCorrect) { $straightCorrect++ }
}
Write-Output "Straight hit (all 3 correct): $straightCorrect / $totalTests = $([math]::Round($straightCorrect/$totalTests*100,1))%"
Write-Output ""

# How often top-3 per position covers the actual (Group 6 coverage)
Write-Output "=== GROUP 6 COVERAGE ==="
Write-Output "If we pick top-3 per position as 9 candidates:"
$group6Correct = 0; $totalTests = 0
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    $allInTop3 = $true
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-GA-Scores $hist $ht $pos
        $top3 = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
        $top3Digits = $top3 | ForEach-Object { $_.Key }
        if ($actual.n[$pos] -notin $top3Digits) { $allInTop3 = $false }
    }
    $totalTests++
    if ($allInTop3) { $group6Correct++ }
}
Write-Output "All 3 digits in top-3: $group6Correct / $totalTests = $([math]::Round($group6Correct/$totalTests*100,1))%"
Write-Output ""

# Distribution of how many positions are correct
Write-Output "=== DISTRIBUTION ==="
$dist = @(0,0,0,0) # 0,1,2,3 positions correct
for ($testIdx = $minTrain; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    $correctCount = 0
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-GA-Scores $hist $ht $pos
        $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
        if ($best.Key -eq $actual.n[$pos]) { $correctCount++ }
    }
    $dist[$correctCount]++
}
Write-Output "0 positions correct: $($dist[0]) / $totalTests = $([math]::Round($dist[0]/$totalTests*100,1))%"
Write-Output "1 position correct:  $($dist[1]) / $totalTests = $([math]::Round($dist[1]/$totalTests*100,1))%"
Write-Output "2 positions correct: $($dist[2]) / $totalTests = $([math]::Round($dist[2]/$totalTests*100,1))%"
Write-Output "3 positions correct: $($dist[3]) / $totalTests = $([math]::Round($dist[3]/$totalTests*100,1))%"
