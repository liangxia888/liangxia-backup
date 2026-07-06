# FC3D Group 6 Analysis - Find best strategies
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}

Write-Output "=== FC3D GROUP 6 HISTORICAL ANALYSIS ==="
Write-Output "Total periods: $($data.Count)"
Write-Output ""

# Group 6 probability math:
# 5 codes: C(5,3) / C(10,3) = 10/120 = 8.33% per draw
# But we pick smartly, so should be higher
# 6 codes: C(6,3) / C(10,3) = 20/120 = 16.67%
# 7 codes: C(7,3) / C(10,3) = 35/120 = 29.17%

# Strategy 1: Frequency-based (top N digits overall)
Write-Output "--- STRATEGY 1: FREQUENCY-BASED ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $freq = @{}
        for ($i=0;$i-lt 10;$i++){$freq[$i]=0}
        foreach ($r in $train) {
            $freq[$r.n[0]]++; $freq[$r.n[1]]++; $freq[$r.n[2]]++
        }
        $topN = ($freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) {
            if ($topN -notcontains $d) { $allIn = $false; break }
        }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  Top-$n freq: $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy 2: Recent frequency (last N periods)
Write-Output ""
Write-Output "--- STRATEGY 2: RECENT FREQUENCY ---"
foreach ($win in @(20, 30, 50, 75)) {
    foreach ($n in @(5,6,7)) {
        $correct = 0; $total = 0
        for ($t = 150; $t -lt $data.Count; $t++) {
            $start = [Math]::Max(0, $t-$win)
            $train = $data[$start..($t-1)]
            $freq = @{}
            for ($i=0;$i-lt 10;$i++){$freq[$i]=0}
            foreach ($r in $train) {
                $freq[$r.n[0]]++; $freq[$r.n[1]]++; $freq[$r.n[2]]++
            }
            $topN = ($freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
            $actual = $data[$t].n
            $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
            $allIn = $true
            foreach ($d in $unique) {
                if ($topN -notcontains $d) { $allIn = $false; break }
            }
            if ($allIn) { $correct++ }
            $total++
        }
        Write-Output "  Recent=$win Top-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
    }
}

# Strategy 3: Position-frequency weighted
Write-Output ""
Write-Output "--- STRATEGY 3: POSITION-FREQUENCY WEIGHTED ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $bai = @{}; $shi = @{}; $ge = @{}
        for ($i=0;$i-lt 10;$i++){$bai[$i]=0;$shi[$i]=0;$ge[$i]=0}
        foreach ($r in $train) {
            $bai[$r.n[0]]++; $shi[$r.n[1]]++; $ge[$r.n[2]]++
        }
        # Combine position scores
        $combined = @{}
        for ($i=0;$i-lt 10;$i++){$combined[$i]=$bai[$i]+$shi[$i]+$ge[$i]}
        $topN = ($combined.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) {
            if ($topN -notcontains $d) { $allIn = $false; break }
        }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  PosWeighted Top-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy 4: Transition-informed (use last draw to weight)
Write-Output ""
Write-Output "--- STRATEGY 4: TRANSITION-INFORMED ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $last = $train[-1].n
        
        # Build transition matrix
        $trans = @{}
        for ($i=0;$i-lt 10;$i++){$trans[$i]=@{};for($j=0;$j-lt 10;$j++){$trans[$i][$j]=0}}
        for ($i=1;$i-lt $train.Count;$i++) {
            for ($p=0;$p-lt 3;$p++) {
                $trans[$train[$i-1].n[$p]][$train[$i].n[$p]]++
            }
        }
        
        # Score each digit by transition probability from last draw
        $scores = @{}
        for ($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for ($p=0;$p-lt 3;$p++) {
            for ($d=0;$d-lt 10;$d++) {
                $scores[$d] += $trans[$last[$p]][$d]
            }
        }
        
        # Also add frequency
        $freq = @{}
        for ($i=0;$i-lt 10;$i++){$freq[$i]=0}
        foreach ($r in $train) { $freq[$r.n[0]]++; $freq[$r.n[1]]++; $freq[$r.n[2]]++ }
        for ($d=0;$d-lt 10;$d++) { $scores[$d] += $freq[$d] * 0.3 }
        
        $topN = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) {
            if ($topN -notcontains $d) { $allIn = $false; break }
        }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  TransInformed Top-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy 5: Exclude cold digits (pick from hot pool)
Write-Output ""
Write-Output "--- STRATEGY 5: HOT POOL EXCLUSION ---"
foreach ($coldN in @(2,3,4)) {
    $pickN = 10 - $coldN
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $freq = @{}
        for ($i=0;$i-lt 10;$i++){$freq[$i]=0}
        foreach ($r in $train) {
            $freq[$r.n[0]]++; $freq[$r.n[1]]++; $freq[$r.n[2]]++
        }
        # Remove coldest N digits
        $coldDigits = ($freq.GetEnumerator() | Sort-Object Value | Select-Object -First $coldN).Key
        $hotPool = @()
        for ($d=0;$d-lt 10;$d++) { if ($coldDigits -notcontains $d) { $hotPool += $d } }
        
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) {
            if ($hotPool -notcontains $d) { $allIn = $false; break }
        }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  Exclude-$coldN-cold (pick $pickN): $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy 6: Combo - recent freq + transition
Write-Output ""
Write-Output "--- STRATEGY 6: COMBO (RECENT FREQ + TRANSITION) ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $last = $train[-1].n
        
        # Recent frequency (30 periods)
        $start = [Math]::Max(0, $t-30)
        $recent = $data[$start..($t-1)]
        $rfreq = @{}
        for ($i=0;$i-lt 10;$i++){$rfreq[$i]=0}
        foreach ($r in $recent) { $rfreq[$r.n[0]]++; $rfreq[$r.n[1]]++; $rfreq[$r.n[2]]++ }
        
        # Transition
        $trans = @{}
        for ($i=0;$i-lt 10;$i++){$trans[$i]=0}
        for ($p=0;$p-lt 3;$p++) {
            for ($i=1;$i-lt $train.Count;$i++) {
                if ($train[$i-1].n[$p] -eq $last[$p]) { $trans[$train[$i].n[$p]]++ }
            }
        }
        
        # Combined score
        $scores = @{}
        for ($d=0;$d-lt 10;$d++){$scores[$d] = $rfreq[$d] + $trans[$d] * 2}
        
        $topN = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) {
            if ($topN -notcontains $d) { $allIn = $false; break }
        }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  Combo Top-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "=== THEORETICAL MAX ==="
Write-Output "5 codes: $([math]::Round(10/120*100,1))% random"
Write-Output "6 codes: $([math]::Round(20/120*100,1))% random"
Write-Output "7 codes: $([math]::Round(35/120*100,1))% random"
