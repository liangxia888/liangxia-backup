# FC3D Deep Optimization - Multiple Advanced Strategies
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }

Write-Output "=== ADVANCED OPTIMIZATION SUITE ==="
Write-Output ""

# Strategy A: Position Interaction Model
# Some digit combinations across positions may be more likely
Write-Output "--- A: POSITION INTERACTION ---"
$correct = 0; $total = 0
for ($t = 150; $t -lt $data.Count; $t++) {
    $pred = @(-1,-1,-1)
    # Build joint distribution from training data
    $joint = @{}
    for ($a=0;$a-lt 10;$a++){for($b=0;$b-lt 10;$b++){for($c=0;$c-lt 10;$c++){$joint["$a$b$c"]=0}}}
    for ($i=0;$i-lt $t;$i++) {
        $key = "$($data[$i].n[0])$($data[$i].n[1])$($data[$i].n[2])"
        $joint[$key]++
    }
    # Also add transition from last draw
    $last = $data[$t-1].n
    $transJoint = @{}
    for ($a=0;$a-lt 10;$a++){for($b=0;$b-lt 10;$b++){for($c=0;$c-lt 10;$c++){$transJoint["$a$b$c"]=0}}}
    for ($i=1;$i-lt $t;$i++) {
        if ($data[$i-1].n[0] -eq $last[0] -and $data[$i-1].n[1] -eq $last[1] -and $data[$i-1].n[2] -eq $last[2]) {
            $key = "$($data[$i].n[0])$($data[$i].n[1])$($data[$i].n[2])"
            $transJoint[$key]++
        }
    }
    # Combine: frequency + transition
    $best = ""; $bestScore = -1
    for ($a=0;$a-lt 10;$a++){for($b=0;$b-lt 10;$b++){for($c=0;$c-lt 10;$c++){
        $key = "$a$b$c"
        $s = $joint[$key] * 0.3 + $transJoint[$key] * 5
        if ($s -gt $bestScore) { $bestScore = $s; $best = $key }
    }}}
    $pred = @([int]$best[0]-48, [int]$best[1]-48, [int]$best[2]-48)
    $actual = $data[$t].n
    $posCorrect = 0
    for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
    if ($posCorrect -ge 1) { $correct++ }
    $total++
}
Write-Output "  Joint+Trans: $correct / $total = $([math]::Round($correct/$total*100,1))%"

# Strategy B: Sliding window GA with auto-calibration
Write-Output ""
Write-Output "--- B: SLIDING WINDOW GA AUTO-CALIBRATE ---"
$windowSizes = @(80, 100, 120, 150)
foreach ($w in $windowSizes) {
    $correct = 0; $total = 0
    for ($t = [Math]::Max($w, 150); $t -lt $data.Count; $t++) {
        $train = $data[($t-$w)..($t-1)]
        $pred = @(-1,-1,-1)
        for ($pos = 0; $pos -lt 3; $pos++) {
            # Build position-specific scores from training window
            $freq = @{}; for($i=0;$i-lt 10;$i++){$freq[$i]=0}
            foreach ($r in $train) { $freq[$r.n[$pos]]++ }
            
            $trans = @{}; for($i=0;$i-lt 10;$i++){$trans[$i]=@{};for($j=0;$j-lt 10;$j++){$trans[$i][$j]=0}}
            for($i=1;$i-lt $train.Count;$i++){$trans[$train[$i-1].n[$pos]][$train[$i].n[$pos]]++}
            
            $last = $train[-1].n[$pos]
            $scores = @{}
            for ($d=0;$d-lt 10;$d++) {
                $scores[$d] = $freq[$d] + $trans[$last][$d] * 3
            }
            $pred[$pos] = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        }
        $actual = $data[$t].n
        $posCorrect = 0
        for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
        if ($posCorrect -ge 1) { $correct++ }
        $total++
    }
    Write-Output "  Window=$w : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy C: Top-K voting (if actual in top-K per position)
Write-Output ""
Write-Output "--- C: TOP-K VOTING ---"
foreach ($k in @(2,3,4,5)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $allIn = $true
        for ($pos = 0; $pos -lt 3; $pos++) {
            $freq = @{}; for($i=0;$i-lt 10;$i++){$freq[$i]=0}
            foreach ($r in $train) { $freq[$r.n[$pos]]++ }
            $trans = @{}; for($i=0;$i-lt 10;$i++){$trans[$i]=@{};for($j=0;$j-lt 10;$j++){$trans[$i][$j]=0}}
            for($i=1;$i-lt $train.Count;$i++){$trans[$train[$i-1].n[$pos]][$train[$i].n[$pos]]++}
            $last = $train[-1].n[$pos]
            $scores = @{}
            for ($d=0;$d-lt 10;$d++) { $scores[$d] = $freq[$d] + $trans[$last][$d] * 3 }
            $topK = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $k).Key
            if ($topK -notcontains $data[$t].n[$pos]) { $allIn = $false; break }
        }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  Top-$k : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy D: Group 6 with transition-informed frequency
Write-Output ""
Write-Output "--- D: GROUP 6 TRANSITION-INFORMED ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $last = $train[-1].n
        
        # Recent 50 frequency
        $start = [Math]::Max(0, $train.Count-50)
        $rfreq = @{}; for($i=0;$i-lt 10;$i++){$rfreq[$i]=0}
        for ($i=$start;$i-lt $train.Count;$i++) {
            $rfreq[$train[$i].n[0]]++; $rfreq[$train[$i].n[1]]++; $rfreq[$train[$i].n[2]]++
        }
        
        # Transition from last draw digits
        $trans = @{}; for($i=0;$i-lt 10;$i++){$trans[$i]=0}
        for ($p=0;$p-lt 3;$p++) {
            for ($i=1;$i-lt $train.Count;$i++) {
                if ($train[$i-1].n[$p] -eq $last[$p]) { $trans[$train[$i].n[$p]]++ }
            }
        }
        
        # Combined score
        $scores = @{}; for($i=0;$i-lt 10;$i++){$scores[$i]=$rfreq[$i]+$trans[$i]*1.5}
        $topN = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn = $false; break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  TransFreq-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy E: Exclude recent repeats (digits that appeared in last 3 draws are less likely)
Write-Output ""
Write-Output "--- E: ANTI-RECENT (exclude last 3 draw digits) ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        
        # Get digits from last 3 draws
        $recentDigits = @()
        for ($i = [Math]::Max(0, $train.Count-3); $i -lt $train.Count; $i++) {
            $recentDigits += $train[$i].n[0]; $recentDigits += $train[$i].n[1]; $recentDigits += $train[$i].n[2]
        }
        $recentUnique = $recentDigits | Sort-Object -Unique
        
        # Frequency excluding recent
        $freq = @{}; for($i=0;$i-lt 10;$i++){$freq[$i]=0}
        for ($i=0;$i-lt $train.Count-3;$i++) {
            $freq[$train[$i].n[0]]++; $freq[$train[$i].n[1]]++; $freq[$train[$i].n[2]]++
        }
        
        # Pick top N from non-recent digits
        $candidates = $freq.GetEnumerator() | Where-Object { $recentUnique -notcontains $_.Key } | Sort-Object Value -Descending | Select-Object -First $n
        $topN = $candidates.Key
        
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn = $false; break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  AntiRecent-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy F: Sum/digit pattern matching
Write-Output ""
Write-Output "--- F: SUM PATTERN MATCHING ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $lastSum = $train[-1].n[0] + $train[-1].n[1] + $train[-1].n[2]
        
        # Find periods with similar sum (±2)
        $similar = @()
        for ($i=0;$i-lt $train.Count-1;$i++) {
            $s = $train[$i].n[0] + $train[$i].n[1] + $train[$i].n[2]
            if ([Math]::Abs($s - $lastSum) -le 2) { $similar += $i }
        }
        
        # Frequency from similar periods
        $freq = @{}; for($i=0;$i-lt 10;$i++){$freq[$i]=0}
        foreach ($i in $similar) {
            $freq[$train[$i].n[0]]++; $freq[$train[$i].n[1]]++; $freq[$train[$i].n[2]]++
        }
        
        $topN = ($freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn = $false; break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  SumPattern-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "=== BEST STRATEGIES SUMMARY ==="
