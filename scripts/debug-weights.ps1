# Debug: Test known weights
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

Write-Output "Data count: $total"
Write-Output "First: $($data[0].period) = $($data[0].n[0]) $($data[0].n[1]) $($data[0].n[2])"
Write-Output "Last: $($data[$total-1].period) = $($data[$total-1].n[0]) $($data[$total-1].n[1]) $($data[$total-1].n[2])"
Write-Output ""

# Test with known weights for position 0
$pos = 0
$w = @{freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55}

$correct = 0; $t = 0
for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    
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
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] * $w.freq }
        }
    }
    
    $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $w.trans }
    
    $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
    $count = 0
    for ($i = [math]::Max(0, $ht-5); $i -lt $ht; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $w.hot }
    
    $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
    $lastSeen = -1
    for ($i = $ht-2; $i -ge [math]::Max(0, $ht-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $ht - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $w.cold }
    
    $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $w.posfreq }
    
    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    $t++
    if ($best.Key -eq $actual.n[$pos]) { $correct++ }
}

Write-Output "Position $pos (direct): $correct / $t = $([math]::Round($correct/$t*100,1))%"

# Now test with function call
function Get-Score($hist, $ht, $pos, $w) {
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
            if ($nn -ge 0 -and $nn -le 9) { $scores[$nn] += $freq[$d] * $w.freq }
        }
    }
    $transPattern = @{0=@{2=5;4=2;7=4;8=5}; 1=@{2=7;1=0;8=1;9=2}; 2=@{7=4;6=0;4=3;3=2}}
    if ($transPattern[$pos].ContainsKey($digit)) { $scores[$transPattern[$pos][$digit]] += 5 * $w.trans }
    $hotTrans = @{2=7;4=7;0=8;1=6;8=1}
    $count = 0
    for ($i = [math]::Max(0, $ht-5); $i -lt $ht; $i++) { if ($hist[$i].n[$pos] -eq $digit) { $count++ } }
    if ($count -ge 2 -and $hotTrans.ContainsKey($digit)) { $scores[$hotTrans[$digit]] += 5 * $w.hot }
    $coldTrans = @{8=4;9=2;0=9;5=4;6=8}
    $lastSeen = -1
    for ($i = $ht-2; $i -ge [math]::Max(0, $ht-20); $i--) { if ($hist[$i].n[$pos] -eq $digit) { $lastSeen = $i; break } }
    $gap = if ($lastSeen -ge 0) { $ht - 1 - $lastSeen } else { 20 }
    if ($gap -ge 10 -and $coldTrans.ContainsKey($digit)) { $scores[$coldTrans[$digit]] += 4 * $w.cold }
    $posFreq = @{0=@{2=23;4=20;6=16;5=16;0=14}; 1=@{1=22;8=18;2=16;6=15;0=15}; 2=@{4=20;2=19;6=17;0=16;7=16}}
    foreach ($d in $posFreq[$pos].Keys) { $scores[$d] += $posFreq[$pos][$d] / 10 * $w.posfreq }
    return $scores
}

$correct = 0; $t = 0
for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    $scores = Get-Score $hist $ht $pos $w
    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    $t++
    if ($best.Key -eq $actual.n[$pos]) { $correct++ }
}

Write-Output "Position $pos (function): $correct / $t = $([math]::Round($correct/$t*100,1))%"

# Test random weights
Write-Output ""
Write-Output "Testing random weights..."
$randW = @{freq=0.5; trans=0.5; hot=0.5; cold=0.5; posfreq=0.5}
$correct = 0; $t = 0
for ($testIdx = 50; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $ht = $hist.Count
    $actual = $data[$testIdx + 1]
    $scores = Get-Score $hist $ht $pos $randW
    $best = $scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
    $t++
    if ($best.Key -eq $actual.n[$pos]) { $correct++ }
}
Write-Output "Position $pos (random): $correct / $t = $([math]::Round($correct/$t*100,1))%"
