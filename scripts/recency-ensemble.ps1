# FC3D Recency-Weighted Ensemble - Larger OOS Test
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }

Write-Output "=== RECENCY-WEIGHTED ENSEMBLE (LARGE OOS) ==="
Write-Output "Test on last 150 periods"
Write-Output ""

# Test different decay values on 150 periods
$decays = @(0.95, 0.97, 0.99, 0.995, 0.999)
foreach ($decay in $decays) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $pred = @(-1,-1,-1)
        for ($p = 0; $p -lt 3; $p++) {
            $digitScores = @{}
            for ($d = 0; $d -lt 10; $d++) { $digitScores[$d] = 0 }
            
            # Use all available history with exponential decay
            $n = $t
            for ($i = 0; $i -lt $n; $i++) {
                $w = [Math]::Pow($decay, $n - $i - 1)
                $digitScores[$data[$i].n[$p]] += $w
            }
            
            # Add transition signal
            $last = $data[$t-1].n
            for ($d = 0; $d -lt 10; $d++) {
                $transCount = 0
                for ($i = 1; $i -lt $n; $i++) {
                    if ($data[$i-1].n[$p] -eq $last[$p] -and $data[$i].n[$p] -eq $d) {
                        $transCount += [Math]::Pow($decay, $n - $i - 1)
                    }
                }
                $digitScores[$d] += 2.0 * $transCount
            }
            
            $pred[$p] = ($digitScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        }
        
        $actual = $data[$t].n
        $posCorrect = 0
        for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
        if ($posCorrect -ge 1) { $correct++ }
        $total++
    }
    $acc = [math]::Round($correct/$total*100,1)
    Write-Output "  Decay=$decay : $correct / $total = $acc%"
}

Write-Output ""
Write-Output "=== COMPARE WITH GA BASELINE ==="
# Run GA baseline on same 150 periods for fair comparison
$posWeights = @{
    Bai = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}
    Shi = @{freq=0.77; trans=0.94; hot=0.32; cold=0.69; posfreq=0.9}
    Ge  = @{freq=0.05; trans=0.3;  hot=0.54; cold=0.19; posfreq=0.63}
}
$posNames = @("Bai","Shi","Ge")
$transPattern = @{
    Bai = @{2=5; 4=2; 7=4; 8=5}
    Shi = @{2=7; 1=0; 8=1; 9=2}
    Ge  = @{7=4; 6=0; 4=3; 3=2}
}
$hotTrans = @{2=7; 4=7; 0=8; 1=6; 8=1}
$coldTrans = @{8=4; 9=2; 0=9; 5=4; 6=8}
$posFreq = @{
    Bai = @{2=23; 4=20; 6=16; 5=16; 0=14}
    Shi = @{1=22; 8=18; 2=16; 6=15; 0=15}
    Ge  = @{4=20; 2=19; 6=17; 0=16; 7=16}
}

function Get-Scores($hist, $histTotal, $pos) {
    $pn = $posNames[$pos]
    $weights = $posWeights[$pn]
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
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] * $weights.freq }
        }
    }
    if ($transPattern[$pn].ContainsKey($digit)) { $scores[$transPattern[$pn][$digit]] += 5 * $weights.trans }
    $count = 0
    for ($i = [math]::Max(0, $histTotal-5); $i -lt $histTotal; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $weights.hot }
    $lastSeen = -1
    for ($i = $histTotal-2; $i -ge [math]::Max(0, $histTotal-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $histTotal - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $weights.cold }
    foreach ($d in $posFreq[$pn].Keys) { $scores[$d] += $posFreq[$pn][$d] / 10 * $weights.posfreq }
    return $scores
}

$correct = 0; $total = 0
for ($t = 150; $t -lt $data.Count; $t++) {
    $pred = @(-1,-1,-1)
    for ($pos = 0; $pos -lt 3; $pos++) {
        $scores = Get-Scores $data[0..($t-1)] $t $pos
        $pred[$pos] = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
    }
    $actual = $data[$t].n
    $posCorrect = 0
    for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
    if ($posCorrect -ge 1) { $correct++ }
    $total++
}
$acc = [math]::Round($correct/$total*100,1)
Write-Output "  GA baseline: $correct / $total = $acc%"

Write-Output ""
Write-Output "=== HYBRID: GA + RECENCY WEIGHTED ==="
# Combine GA scores with recency-weighted scores
foreach ($decay in @(0.99, 0.995, 0.999)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $pred = @(-1,-1,-1)
        for ($pos = 0; $pos -lt 3; $pos++) {
            # GA scores
            $gaScores = Get-Scores $data[0..($t-1)] $t $pos
            
            # Recency-weighted frequency
            $rwScores = @{}
            for ($d = 0; $d -lt 10; $d++) { $rwScores[$d] = 0 }
            for ($i = 0; $i -lt $t; $i++) {
                $w = [Math]::Pow($decay, $t - $i - 1)
                $rwScores[$data[$i].n[$pos]] += $w
            }
            
            # Normalize both
            $gaMax = ($gaScores.Values | Measure-Object -Maximum).Maximum
            $gaMin = ($gaScores.Values | Measure-Object -Minimum).Minimum
            $rwMax = ($rwScores.Values | Measure-Object -Maximum).Maximum
            $rwMin = ($rwScores.Values | Measure-Object -Minimum).Minimum
            
            $combined = @{}
            for ($d = 0; $d -lt 10; $d++) {
                $gaNorm = if ($gaMax - $gaMin -gt 0) { ($gaScores[$d] - $gaMin) / ($gaMax - $gaMin) } else { 0.5 }
                $rwNorm = if ($rwMax - $rwMin -gt 0) { ($rwScores[$d] - $rwMin) / ($rwMax - $rwMin) } else { 0.5 }
                $combined[$d] = $gaNorm * 0.6 + $rwNorm * 0.4
            }
            
            $pred[$pos] = ($combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        }
        
        $actual = $data[$t].n
        $posCorrect = 0
        for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
        if ($posCorrect -ge 1) { $correct++ }
        $total++
    }
    $acc = [math]::Round($correct/$total*100,1)
    Write-Output "  Hybrid(GA60+RW40,decay=$decay): $correct / $total = $acc%"
}

# Try different GA/RW ratios
Write-Output ""
Write-Output "=== GA/RW RATIO OPTIMIZATION ==="
foreach ($gaW in @(0.3, 0.4, 0.5, 0.6, 0.7)) {
    $rwW = 1 - $gaW
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $pred = @(-1,-1,-1)
        for ($pos = 0; $pos -lt 3; $pos++) {
            $gaScores = Get-Scores $data[0..($t-1)] $t $pos
            $rwScores = @{}
            for ($d = 0; $d -lt 10; $d++) { $rwScores[$d] = 0 }
            for ($i = 0; $i -lt $t; $i++) {
                $w = [Math]::Pow(0.995, $t - $i - 1)
                $rwScores[$data[$i].n[$pos]] += $w
            }
            $gaMax = ($gaScores.Values | Measure-Object -Maximum).Maximum
            $gaMin = ($gaScores.Values | Measure-Object -Minimum).Minimum
            $rwMax = ($rwScores.Values | Measure-Object -Maximum).Maximum
            $rwMin = ($rwScores.Values | Measure-Object -Minimum).Minimum
            $combined = @{}
            for ($d = 0; $d -lt 10; $d++) {
                $gaNorm = if ($gaMax - $gaMin -gt 0) { ($gaScores[$d] - $gaMin) / ($gaMax - $gaMin) } else { 0.5 }
                $rwNorm = if ($rwMax - $rwMin -gt 0) { ($rwScores[$d] - $rwMin) / ($rwMax - $rwMin) } else { 0.5 }
                $combined[$d] = $gaNorm * $gaW + $rwNorm * $rwW
            }
            $pred[$pos] = ($combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        }
        $actual = $data[$t].n
        $posCorrect = 0
        for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
        if ($posCorrect -ge 1) { $correct++ }
        $total++
    }
    $acc = [math]::Round($correct/$total*100,1)
    Write-Output "  GA=$gaW RW=$rwW : $correct / $total = $acc%"
}
