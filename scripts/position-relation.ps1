# 位置关系分析 - 凉夏进化版3.0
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

Write-Output "=== POSITION RELATIONSHIP ANALYSIS ==="
Write-Output ""

# === 1. POSITION DIFFERENCE ANALYSIS ===
Write-Output "===== 1. POSITION DIFFERENCE ANALYSIS ====="
# When Bai=X, what is the difference Shi-X and Ge-X?
$baiShiDiff = @{}
$baiGeDiff = @{}
$shiGeDiff = @{}

for ($i = 0; $i -lt $total; $i++) {
    $bs = $data[$i].n[1] - $data[$i].n[0]
    $bg = $data[$i].n[2] - $data[$i].n[0]
    $sg = $data[$i].n[2] - $data[$i].n[1]
    
    if (-not $baiShiDiff.ContainsKey($bs)) { $baiShiDiff[$bs] = 0 }
    $baiShiDiff[$bs]++
    
    if (-not $baiGeDiff.ContainsKey($bg)) { $baiGeDiff[$bg] = 0 }
    $baiGeDiff[$bg]++
    
    if (-not $shiGeDiff.ContainsKey($sg)) { $shiGeDiff[$sg] = 0 }
    $shiGeDiff[$sg]++
}

Write-Output "Bai-Shi difference distribution:"
$sortedBS = $baiShiDiff.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($d in $sortedBS) {
    $pct = [math]::Round($d.Value / $total * 100, 1)
    Write-Output "  $($d.Key): $($d.Value)x ($pct%)"
}

Write-Output "Bai-Ge difference distribution:"
$sortedBG = $baiGeDiff.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($d in $sortedBG) {
    $pct = [math]::Round($d.Value / $total * 100, 1)
    Write-Output "  $($d.Key): $($d.Value)x ($pct%)"
}

Write-Output "Shi-Ge difference distribution:"
$sortedSG = $shiGeDiff.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($d in $sortedSG) {
    $pct = [math]::Round($d.Value / $total * 100, 1)
    Write-Output "  $($d.Key): $($d.Value)x ($pct%)"
}
Write-Output ""

# === 2. POSITION RATIO ANALYSIS ===
Write-Output "===== 2. POSITION RATIO ANALYSIS ====="
# When Bai=X, what is the ratio Shi/X and Ge/X?
$baiShiRatio = @{}
$baiGeRatio = @{}

for ($i = 0; $i -lt $total; $i++) {
    if ($data[$i].n[0] -gt 0) {
        $bsr = [math]::Round($data[$i].n[1] / $data[$i].n[0], 1)
        $bgr = [math]::Round($data[$i].n[2] / $data[$i].n[0], 1)
        
        if (-not $baiShiRatio.ContainsKey($bsr)) { $baiShiRatio[$bsr] = 0 }
        $baiShiRatio[$bsr]++
        
        if (-not $baiGeRatio.ContainsKey($bgr)) { $baiGeRatio[$bgr] = 0 }
        $baiGeRatio[$bgr]++
    }
}

Write-Output "Bai-Shi ratio distribution (top 5):"
$sortedBSR = $baiShiRatio.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($r in $sortedBSR) {
    $pct = [math]::Round($r.Value / $total * 100, 1)
    Write-Output "  $($r.Key): $($r.Value)x ($pct%)"
}

Write-Output "Bai-Ge ratio distribution (top 5):"
$sortedBGR = $baiGeRatio.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($r in $sortedBGR) {
    $pct = [math]::Round($r.Value / $total * 100, 1)
    Write-Output "  $($r.Key): $($r.Value)x ($pct%)"
}
Write-Output ""

# === 3. POSITION SUM ANALYSIS ===
Write-Output "===== 3. POSITION SUM ANALYSIS ====="
# When Bai=X, what is the sum Shi+X and Ge+X?
$baiShiSum = @{}
$baiGeSum = @{}

for ($i = 0; $i -lt $total; $i++) {
    $bss = $data[$i].n[1] + $data[$i].n[0]
    $bgs = $data[$i].n[2] + $data[$i].n[0]
    
    if (-not $baiShiSum.ContainsKey($bss)) { $baiShiSum[$bss] = 0 }
    $baiShiSum[$bss]++
    
    if (-not $baiGeSum.ContainsKey($bgs)) { $baiGeSum[$bgs] = 0 }
    $baiGeSum[$bgs]++
}

Write-Output "Bai+Shi sum distribution (top 5):"
$sortedBSS = $baiShiSum.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($s in $sortedBSS) {
    $pct = [math]::Round($s.Value / $total * 100, 1)
    Write-Output "  $($s.Key): $($s.Value)x ($pct%)"
}

Write-Output "Bai+Ge sum distribution (top 5):"
$sortedBGS = $baiGeSum.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($s in $sortedBGS) {
    $pct = [math]::Round($s.Value / $total * 100, 1)
    Write-Output "  $($s.Key): $($s.Value)x ($pct%)"
}
Write-Output ""

# === 4. POSITION MODULO ANALYSIS ===
Write-Output "===== 4. POSITION MODULO ANALYSIS ====="
# When Bai=X mod 3, what is Shi mod 3 and Ge mod 3?
$baiShiMod3 = @{}
$baiGeMod3 = @{}

for ($i = 0; $i -lt $total; $i++) {
    $bsm = ($data[$i].n[1] - $data[$i].n[0]) % 3
    $bgm = ($data[$i].n[2] - $data[$i].n[0]) % 3
    
    if (-not $baiShiMod3.ContainsKey($bsm)) { $baiShiMod3[$bsm] = 0 }
    $baiShiMod3[$bsm]++
    
    if (-not $baiGeMod3.ContainsKey($bgm)) { $baiGeMod3[$bgm] = 0 }
    $baiGeMod3[$bgm]++
}

Write-Output "Bai-Shi mod 3 distribution:"
$sortedBSM = $baiShiMod3.GetEnumerator() | Sort-Object Value -Descending
foreach ($m in $sortedBSM) {
    $pct = [math]::Round($m.Value / $total * 100, 1)
    Write-Output "  $($m.Key): $($m.Value)x ($pct%)"
}

Write-Output "Bai-Ge mod 3 distribution:"
$sortedBGM = $baiGeMod3.GetEnumerator() | Sort-Object Value -Descending
foreach ($m in $sortedBGM) {
    $pct = [math]::Round($m.Value / $total * 100, 1)
    Write-Output "  $($m.Key): $($m.Value)x ($pct%)"
}
Write-Output ""

# === 5. POSITION PATTERN PREDICTION ===
Write-Output "===== 5. POSITION PATTERN PREDICTION ====="
# Based on current Bai value, predict Shi and Ge using patterns
$last = $data[$total-1]
Write-Output "Current: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

# Find historical cases where Bai was the same as current
$similarCases = @()
for ($i = 0; $i -lt $total - 1; $i++) {
    if ($data[$i].n[0] -eq $last.n[0]) {
        $similarCases += @{
            period = $data[$i].period
            n = $data[$i].n
            nextN = $data[$i+1].n
        }
    }
}

Write-Output "Historical cases with Bai=$($last.n[0]): $($similarCases.Count)"
if ($similarCases.Count -ge 3) {
    Write-Output "Next period patterns:"
    $shiFreq = @{}
    $geFreq = @{}
    for ($d = 0; $d -le 9; $d++) { $shiFreq[$d] = 0; $geFreq[$d] = 0 }
    
    foreach ($case in $similarCases) {
        $shiFreq[$case.nextN[1]]++
        $geFreq[$case.nextN[2]]++
    }
    
    $topShi = $shiFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    $topGe = $geFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 3
    
    $shiStr = ($topShi | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    $geStr = ($topGe | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ", "
    
    Write-Output "  Shi: $shiStr"
    Write-Output "  Ge: $geStr"
}
Write-Output ""

# === 6. BACKTEST WITH POSITION PATTERNS ===
Write-Output "===== 6. BACKTEST WITH POSITION PATTERNS ==="
$correct = 0
$totalTests = 0
$minHistory = 30

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    $lastHist = $hist[$histTotal-1]
    
    # Find similar cases
    $similar = @()
    for ($i = 0; $i -lt $histTotal - 1; $i++) {
        if ($hist[$i].n[0] -eq $lastHist.n[0]) {
            $similar += $hist[$i+1]
        }
    }
    
    if ($similar.Count -ge 3) {
        # Predict Shi and Ge based on similar cases
        $shiFreq = @{}
        $geFreq = @{}
        for ($d = 0; $d -le 9; $d++) { $shiFreq[$d] = 0; $geFreq[$d] = 0 }
        
        foreach ($case in $similar) {
            $shiFreq[$case.n[1]]++
            $geFreq[$case.n[2]]++
        }
        
        $predShi = ($shiFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        $predGe = ($geFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        
        $totalTests += 2
        if ($predShi -eq $actual.n[1]) { $correct++ }
        if ($predGe -eq $actual.n[2]) { $correct++ }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (Shi+Ge): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
