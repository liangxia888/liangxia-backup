# FC3D Sum+Span Pattern Optimization
$ErrorActionPreference = "SilentlyContinue"
$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}
$data = $data | Sort-Object { $_.period }

Write-Output "=== SUM+SPAN PATTERN PREDICTOR ==="
Write-Output ""

# Predict next draw's digits based on sum/span patterns
Write-Output "--- A: SUM-BASED DIGIT SELECTION ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $last = $train[-1].n
        $lastSum = $last[0]+$last[1]+$last[2]
        $lastSpan = ($last|Measure-Object -Maximum).Maximum - ($last|Measure-Object -Minimum).Minimum
        
        # Find draws with similar sum AND span
        $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for ($i=1;$i-lt $train.Count;$i++) {
            $s = $train[$i].n[0]+$train[$i].n[1]+$train[$i].n[2]
            $sp = ($train[$i].n|Measure-Object -Maximum).Maximum - ($train[$i].n|Measure-Object -Minimum).Minimum
            $sim = 1.0 / (1 + [Math]::Abs($s-$lastSum) + [Math]::Abs($sp-$lastSpan))
            $scores[$train[$i].n[0]] += $sim
            $scores[$train[$i].n[1]] += $sim
            $scores[$train[$i].n[2]] += $sim
        }
        
        $topN = ($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0],$actual[1],$actual[2])|Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn=$false;break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  SumSpanSim-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "--- B: TAIL VALUE PATTERN ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $last = $train[-1].n
        $lastTail = ($last[0]+$last[1]+$last[2]) % 10
        
        $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        for ($i=1;$i-lt $train.Count;$i++) {
            $prevTail = ($train[$i-1].n[0]+$train[$i-1].n[1]+$train[$i-1].n[2]) % 10
            if ($prevTail -eq $lastTail) {
                $scores[$train[$i].n[0]] += 3
                $scores[$train[$i].n[1]] += 3
                $scores[$train[$i].n[2]] += 3
            }
        }
        # Add base frequency
        $start = [Math]::Max(0,$train.Count-75)
        for ($i=$start;$i-lt $train.Count;$i++) {
            $scores[$train[$i].n[0]] += 1; $scores[$train[$i].n[1]] += 1; $scores[$train[$i].n[2]] += 1
        }
        
        $topN = ($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0],$actual[1],$actual[2])|Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn=$false;break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  TailPat-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "--- C: DIGIT PAIR FREQUENCY (last 2 draws) ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        
        # Build pair co-occurrence matrix
        $pairs = @{}
        for ($d=0;$d-lt 10;$d++){$pairs[$d]=@{};for($e=0;$e-lt 10;$e++){$pairs[$d][$e]=0}}
        for ($i=0;$i-lt $train.Count;$i++) {
            $digits = @($train[$i].n[0],$train[$i].n[1],$train[$i].n[2])|Sort-Object -Unique
            for ($a=0;$a-lt $digits.Count;$a++) {
                for ($b=$a+1;$b-lt $digits.Count;$b++) {
                    $pairs[$digits[$a]][$digits[$b]]++
                    $pairs[$digits[$b]][$digits[$a]]++
                }
            }
        }
        
        # Score digits by pair frequency with last draw digits
        $last = $train[-1].n
        $lastUnique = @($last[0],$last[1],$last[2])|Sort-Object -Unique
        $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        
        # Base frequency
        $start = [Math]::Max(0,$train.Count-50)
        for ($i=$start;$i-lt $train.Count;$i++) {
            $scores[$train[$i].n[0]]++; $scores[$train[$i].n[1]]++; $scores[$train[$i].n[2]]++
        }
        
        # Add pair bonus
        for ($d=0;$d-lt 10;$d++) {
            foreach ($ld in $lastUnique) {
                if ($d -ne $ld) { $scores[$d] += $pairs[$d][$ld] * 0.3 }
            }
        }
        
        $topN = ($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0],$actual[1],$actual[2])|Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn=$false;break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  PairFreq-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "--- D: MULTI-WINDOW ENSEMBLE (50+75+100+150) ---"
foreach ($n in @(5,6,7)) {
    $correct = 0; $total = 0
    $windows = @(50,75,100,150)
    for ($t = 150; $t -lt $data.Count; $t++) {
        $train = $data[0..($t-1)]
        $scores = @{}; for($d=0;$d-lt 10;$d++){$scores[$d]=0}
        
        foreach ($w in $windows) {
            $start = [Math]::Max(0,$train.Count-$w)
            $wFreq = @{}; for($d=0;$d-lt 10;$d++){$wFreq[$d]=0}
            for ($i=$start;$i-lt $train.Count;$i++) {
                $wFreq[$train[$i].n[0]]++; $wFreq[$train[$i].n[1]]++; $wFreq[$train[$i].n[2]]++
            }
            # Normalize and add (weight = 1 per window)
            $max = ($wFreq.Values|Measure-Object -Maximum).Maximum
            if ($max -gt 0) {
                for ($d=0;$d-lt 10;$d++) { $scores[$d] += $wFreq[$d] / $max }
            }
        }
        
        $topN = ($scores.GetEnumerator()|Sort-Object Value -Descending|Select-Object -First $n).Key
        $actual = $data[$t].n
        $unique = @($actual[0],$actual[1],$actual[2])|Sort-Object -Unique
        $allIn = $true
        foreach ($d in $unique) { if ($topN -notcontains $d) { $allIn=$false;break } }
        if ($allIn) { $correct++ }
        $total++
    }
    Write-Output "  MultiWin-$n : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

Write-Output ""
Write-Output "--- BEST SUMMARY ---"
Write-Output "Current best: Freq50 7-code=40.7%, SumPat 5-code=15.3%"
