# FC3D Advanced Optimization - Multiple Strategies
param([string]$Mode = "test")
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}

# Feature extraction functions
function Get-FreqScores($d) {
    $bai = @{}; $shi = @{}; $ge = @{}
    for ($i=0;$i-lt 10;$i++){$bai[$i]=0;$shi[$i]=0;$ge[$i]=0}
    foreach ($r in $d) { $bai[$r.n[0]]++; $shi[$r.n[1]]++; $ge[$r.n[2]]++ }
    return @{bai=$bai;shi=$shi;ge=$ge}
}

function Get-TransScores($d) {
    $bai=@{};$shi=@{};ge=@{}
    for($i=0;$i-lt 10;$i++){$bai[$i]=@{};$shi[$i]=@{};$ge[$i]=@{};for($j=0;$j-lt 10;$j++){$bai[$i][$j]=0;$shi[$i][$j]=0;$ge[$i][$j]=0}}
    for($i=1;$i-lt $d.Count;$i++){
        $bai[$d[$i-1].n[0]][$d[$i].n[0]]++
        $shi[$d[$i-1].n[1]][$d[$i].n[1]]++
        $ge[$d[$i-1].n[2]][$d[$i].n[2]]++
    }
    return @{bai=$bai;shi=$shi;ge=$ge}
}

function Get-PosFreqScores($d) {
    $bai=@{};$shi=@{};$ge=@{}
    for($i=0;$i-lt 10;$i++){$bai[$i]=0;$shi[$i]=0;$ge[$i]=0}
    $n = $d.Count; $start = [Math]::Max(0,$n-50)
    for($i=$start;$i-lt $n;$i++){$bai[$d[$i].n[0]]++;$shi[$d[$i].n[1]]++;$ge[$d[$i].n[2]]++}
    return @{bai=$bai;shi=$shi;ge=$ge}
}

function Get-HotColdScores($d) {
    $baiH=@{};$shiH=@{};$geH=@{};$baiC=@{};$shiC=@{};$geC=@{}
    for($i=0;$i-lt 10;$i++){$baiH[$i]=0;$shiH[$i]=0;$geH[$i]=0;$baiC[$i]=0;$shiC[$i]=0;$geC[$i]=0}
    $n=$d.Count;$r=[Math]::Max(0,$n-20)
    $rB=@{};$rS=@{};$rG=@{}
    for($i=0;$i-lt 10;$i++){$rB[$i]=0;$rS[$i]=0;$rG[$i]=0}
    for($i=$r;$i-lt $n;$i++){$rB[$d[$i].n[0]]++;$rS[$d[$i].n[1]]++;$rG[$d[$i].n[2]]++}
    for($i=0;$i-lt 10;$i++){
        if($rB[$i]-ge 2){$baiH[$i]=1}else{$baiC[$i]=1}
        if($rS[$i]-ge 2){$shiH[$i]=1}else{$shiC[$i]=1}
        if($rG[$i]-ge 2){$geH[$i]=1}else{$geC[$i]=1}
    }
    return @{bai=@{h=$baiH;c=$baiC};shi=@{h=$shiH;c=$shiC};ge=@{h=$geH;c=$geC}}
}

function Score-Pos($d, $pos, $digit) {
    $fc = Get-FreqScores $d
    $tc = Get-TransScores $d
    $pf = Get-PosFreqScores $d
    $hc = Get-HotColdScores $d
    $last = $d[-1].n
    
    $s = 0
    # Weights from GA optimization
    $s += 0.2 * $fc.($pos)[$digit]
    $s += 0.55 * $pf.($pos)[$digit]
    $s += 0.78 * $tc.($pos)[$last[[int]$pos]][$digit]
    $s += 0.7 * $hc.($pos).h[$digit]
    $s += 0.15 * $hc.($pos).c[$digit]
    return $s
}

# Strategy 1: Multi-scale ensemble (combine 50, 100, 150, 200, 300 period windows)
Write-Output "=== STRATEGY 1: MULTI-SCALE ENSEMBLE ==="
$windows = @(50, 75, 100, 150, 200)
$correct = 0; $total = 0

for ($t = 250; $t -lt $data.Count; $t++) {
    $pred = @(-1,-1,-1)
    for ($p = 0; $p -lt 3; $p++) {
        $digitScores = @{}
        for ($d = 0; $d -lt 10; $d++) { $digitScores[$d] = 0 }
        
        foreach ($w in $windows) {
            if ($t - $w -lt 0) { continue }
            $train = $data[($t-$w)..($t-1)]
            $score = Score-Pos $train @("bai","shi","ge")[$p] $d
            # Weight by inverse of window (recent windows get more weight)
            $weight = 1.0 / $w
            $digitScores[$d] += $weight * $score
        }
        
        # Normalize
        $maxS = ($digitScores.Values | Measure-Object -Maximum).Maximum
        $minS = ($digitScores.Values | Measure-Object -Minimum).Minimum
        if ($maxS - $minS -gt 0) {
            for ($d=0;$d-lt 10;$d++) { $digitScores[$d] = ($digitScores[$d]-$minS)/($maxS-$minS) }
        }
        
        $pred[$p] = ($digitScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
    }
    
    $actual = $data[$t].n
    $posCorrect = 0
    for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
    if ($posCorrect -ge 1) { $correct++ }
    $total++
}
Write-Output "  Multi-scale ensemble: $correct / $total = $([math]::Round($correct/$total*100,1))%"

# Strategy 2: Recency-weighted ensemble (exponential decay)
Write-Output ""
Write-Output "=== STRATEGY 2: RECENCY-WEIGHTED ENSEMBLE ==="
$decays = @(0.9, 0.95, 0.99, 0.995)
foreach ($decay in $decays) {
    $correct = 0; $total = 0
    for ($t = 250; $t -lt $data.Count; $t++) {
        $pred = @(-1,-1,-1)
        for ($p = 0; $p -lt 3; $p++) {
            $digitScores = @{}
            for ($d = 0; $d -lt 10; $d++) { $digitScores[$d] = 0 }
            
            # Use all 300 periods but with exponential decay weighting
            $train = $data[0..($t-1)]
            $n = $train.Count
            
            # Weighted frequency
            for ($i = 0; $i -lt $n; $i++) {
                $w = [Math]::Pow($decay, $n - $i - 1)
                $digitScores[$train[$i].n[$p]] += $w
            }
            
            # Add last-digit transition
            $last = $train[-1].n
            for ($d = 0; $d -lt 10; $d++) {
                $transCount = 0
                for ($i = 1; $i -lt $n; $i++) {
                    if ($train[$i-1].n[$p] -eq $last[$p] -and $train[$i].n[$p] -eq $d) {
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
    Write-Output "  Decay=$decay : $correct / $total = $([math]::Round($correct/$total*100,1))%"
}

# Strategy 3: Pattern matching (find similar historical sequences)
Write-Output ""
Write-Output "=== STRATEGY 3: PATTERN MATCHING ==="
$correct = 0; $total = 0
$patternLen = 5

for ($t = 250; $t -lt $data.Count; $t++) {
    $pred = @(-1,-1,-1)
    $recent = $data[($t-$patternLen)..($t-1)]
    
    # Find similar patterns in history
    $matches = @()
    for ($i = $patternLen; $i -lt $t - $patternLen; $i++) {
        $matchScore = 0
        for ($j = 0; $j -lt $patternLen; $j++) {
            for ($p = 0; $p -lt 3; $p++) {
                $diff = [Math]::Abs($data[$i-$patternLen+$j].n[$p] - $recent[$j].n[$p])
                if ($diff -eq 0) { $matchScore += 2 }
                elseif ($diff -le 1) { $matchScore += 1 }
            }
        }
        if ($matchScore -ge $patternLen * 2) {
            $matches += @{idx=$i;score=$matchScore}
        }
    }
    
    if ($matches.Count -ge 3) {
        # Use what happened after similar patterns
        $digitScores = @(@{},@{},@{})
        for ($p=0;$p-lt 3;$p++) { for ($d=0;$d-lt 10;$d++) { $digitScores[$p][$d]=0 } }
        
        foreach ($m in $matches | Sort-Object score -Descending | Select-Object -First 10) {
            if ($m.idx -lt $data.Count) {
                $next = $data[$m.idx].n
                for ($p=0;$p-lt 3;$p++) { $digitScores[$p][$next[$p]]++ }
            }
        }
        
        for ($p=0;$p-lt 3;$p++) {
            $pred[$p] = ($digitScores[$p].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        }
    } else {
        # Fallback to frequency
        $fc = Get-FreqScores $data[0..($t-1)]
        for ($p=0;$p-lt 3;$p++) {
            $pred[$p] = ($fc.(@("bai","shi","ge")[$p]).GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        }
    }
    
    $actual = $data[$t].n
    $posCorrect = 0
    for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
    if ($posCorrect -ge 1) { $correct++ }
    $total++
}
Write-Output "  Pattern matching ($patternLen): $correct / $total = $([math]::Round($correct/$total*100,1))%"

# Strategy 4: Position-specific optimal windows
Write-Output ""
Write-Output "=== STRATEGY 4: POSITION-SPECIFIC OPTIMAL WINDOWS ==="
$posWindows = @(@(75, 100, 150), @(50, 75, 100), @(75, 100, 150))
$correct = 0; $total = 0

for ($t = 250; $t -lt $data.Count; $t++) {
    $pred = @(-1,-1,-1)
    for ($p = 0; $p -lt 3; $p++) {
        $bestScore = -1; $bestDigit = 0
        foreach ($w in $posWindows[$p]) {
            if ($t - $w -lt 0) { continue }
            $train = $data[($t-$w)..($t-1)]
            for ($d = 0; $d -lt 10; $d++) {
                $s = Score-Pos $train @("bai","shi","ge")[$p] $d
                if ($s -gt $bestScore) { $bestScore = $s; $bestDigit = $d }
            }
        }
        $pred[$p] = $bestDigit
    }
    
    $actual = $data[$t].n
    $posCorrect = 0
    for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
    if ($posCorrect -ge 1) { $correct++ }
    $total++
}
Write-Output "  Position-specific windows: $correct / $total = $([math]::Round($correct/$total*100,1))%"

# Strategy 5: GA with optimized window per position
Write-Output ""
Write-Output "=== STRATEGY 5: GA PER-POSITION WINDOW OPTIMIZATION ==="
# Test all combinations of windows for 3 positions
$bestAcc = 0; $bestCombo = @(100,100,100)
$windowOptions = @(50, 75, 100, 150, 200)

foreach ($wb in $windowOptions) {
    foreach ($ws in $windowOptions) {
        foreach ($wg in $windowOptions) {
            $correct = 0; $total = 0
            for ($t = 250; $t -lt $data.Count; $t++) {
                $pred = @(-1,-1,-1)
                $windows = @($wb, $ws, $wg)
                for ($p = 0; $p -lt 3; $p++) {
                    $w = $windows[$p]
                    if ($t - $w -lt 0) { continue }
                    $train = $data[($t-$w)..($t-1)]
                    $digitScores = @{}
                    for ($d=0;$d-lt 10;$d++) { $digitScores[$d] = Score-Pos $train @("bai","shi","ge")[$p] $d }
                    $pred[$p] = ($digitScores.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
                }
                $actual = $data[$t].n
                $posCorrect = 0
                for ($p=0;$p-lt 3;$p++) { if ($pred[$p] -eq $actual[$p]) { $posCorrect++ } }
                if ($posCorrect -ge 1) { $correct++ }
                $total++
            }
            $acc = [math]::Round($correct/$total*100,1)
            if ($acc -gt $bestAcc) {
                $bestAcc = $acc
                $bestCombo = @($wb, $ws, $wg)
                Write-Output "  New best: Bai=$wb Shi=$ws Ge=$wg -> $acc%"
            }
        }
    }
}
Write-Output ""
Write-Output "Best per-position windows: Bai=$($bestCombo[0]) Shi=$($bestCombo[1]) Ge=$($bestCombo[2])"
Write-Output "Best accuracy: $bestAcc%"
