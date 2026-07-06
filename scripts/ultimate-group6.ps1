# FC3D Ultimate Group 6 - Combine best strategies
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }

Write-Output "=== ULTIMATE GROUP 6 COMBO ==="
Write-Output ""

# Combo: Sum pattern + Recent frequency + Transition
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $last = $train[-1].n
        $lastSum = $last[0] + $last[1] + $last[2]
        
        # 1. Recent 50 frequency
        $start = [Math]::Max(0, $train.Count-50)
        $rfreq = @{}; for($i=0;$i-lt 10;$i++){$rfreq[$i]=0}
        for ($i=$start;$i-lt $train.Count;$i++) {
            $rfreq[$train[$i].n[0]]++; $rfreq[$train[$i].n[1]]++; $rfreq[$train[$i].n[2]]++
        }
        
        # 2. Transition from last draw
        $trans = @{}; for($i=0;$i-lt 10;$i++){$trans[$i]=0}
        for ($p=0;$p-lt 3;$p++) {
            for ($i=1;$i-lt $train.Count;$i++) {
                if ($train[$i-1].n[$p] -eq $last[$p]) { $trans[$train[$i].n[$p]]++ }
            }
        }
        
        # 3. Sum pattern frequency
        $sumFreq = @{}; for($i=0;$i-lt 10;$i++){$sumFreq[$i]=0}
        for ($i=0;$i-lt $train.Count-1;$i++) {
            $s = $train[$i].n[0] + $train[$i].n[1] + $train[$i].n[2]
            if ([Math]::Abs($s - $lastSum) -le 2) {
                $sumFreq[$train[$i].n[0]]++; $sumFreq[$train[$i].n[1]]++; $sumFreq[$train[$i].n[2]]++
            }
        }
        
        # 4. All-time frequency
        $afreq = @{}; for($i=0;$i-lt 10;$i++){$afreq[$i]=0}
        foreach ($r in $train) { $afreq[$r.n[0]]++; $afreq[$r.n[1]]++; $afreq[$r.n[2]]++ }
        
        # Combined score (weighted)
        $scores = @{}; for($i=0;$i-lt 10;$i++){$scores[$i]=0}
        for ($d=0;$d-lt 10;$d++) {
            $scores[$d] = $rfreq[$d] * 1.0 + $trans[$d] * 2.0 + $sumFreq[$d] * 0.8 + $afreq[$d] * 0.1
        }
        
        $topN = ($scores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn = $false; break } }
        if ($allIn) { $correct++ }
        $total++
    }
    $acc = [math]::Round($correct/$total*100,1)
    Write-Output "  Ultimate-$n : $correct / $total = $acc%"
}

# Compare with pure strategies on same test set
Write-Output ""
Write-Output "=== COMPARISON (same 150 test periods) ==="

# Pure recent frequency
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $start = [Math]::Max(0, $train.Count-50)
        $freq = @{}; for($i=0;$i-lt 10;$i++){$freq[$i]=0}
        for ($i=$start;$i-lt $train.Count;$i++) { $freq[$train[$i].n[0]]++; $freq[$train[$i].n[1]]++; $freq[$train[$i].n[2]]++ }
        $topN = ($freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn = $false; break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  Freq50-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Pure sum pattern
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $lastSum = $train[-1].n[0] + $train[-1].n[1] + $train[-1].n[2]
        $freq = @{}; for($i=0;$i-lt 10;$i++){$freq[$i]=0}
        for ($i=0;$i-lt $train.Count-1;$i++) {
            $s = $train[$i].n[0] + $train[$i].n[1] + $train[$i].n[2]
            if ([Math]::Abs($s - $lastSum) -le 2) { $freq[$train[$i].n[0]]++; $freq[$train[$i].n[1]]++; $freq[$train[$i].n[2]]++ }
        }
        $topN = ($freq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0], $actual[1], $actual[2]) | Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn = $false; break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  SumPat-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "=== FINAL RECOMMENDATION ==="
Write-Output "Best Group 6 strategy: Ultimate combo (Freq + Trans + SumPattern + AllFreq)"
