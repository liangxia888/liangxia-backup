# FC3D Adaptive Window Strategy
param([string]$Mode = "predict")
$ErrorActionPreference = "SilentlyContinue"

$allLines = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-complete.csv" -Encoding UTF8
$data = @()
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $data += @{ period = $matches[1]; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
    }
}

function Score($trainData, $bai, $shi, $ge) {
    $n = $trainData.Count
    if ($n -lt 50) { return 0 }
    
    $w = @{ freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55 }
    $score = 0
    
    # Frequency
    $fc = Get-FeatureCounts $trainData
    $score += $w.freq * ($fc.bai[$bai] + $fc.shi[$shi] + $fc.ge[$ge])
    
    # Position frequency
    $pf = Get-PosFreq $trainData
    $score += $w.posfreq * ($pf.bai[$bai] + $pf.shi[$shi] + $pf.ge[$ge])
    
    # Transition
    $tc = Get-TransCounts $trainData
    $last = $trainData[-1].n
    $score += $w.trans * ($tc.bai[$last[0]][$bai] + $tc.shi[$last[1]][$shi] + $tc.ge[$last[2]][$ge])
    
    # Hot/cold
    $hc = Get-HotCold $trainData
    $score += $w.hot * ($hc.bai.hot[$bai] + $hc.shi.hot[$shi] + $hc.ge.hot[$ge])
    $score += $w.cold * ($hc.bai.cold[$bai] + $hc.shi.cold[$shi] + $hc.ge.cold[$ge])
    
    return $score
}

function Get-FeatureCounts($d) {
    $bai = @{}; $shi = @{}; $ge = @{}
    for ($i=0;$i -lt 10;$i++) { $bai[$i]=0; $shi[$i]=0; $ge[$i]=0 }
    foreach ($row in $d) {
        $bai[$row.n[0]]++
        $shi[$row.n[1]]++
        $ge[$row.n[2]]++
    }
    return @{ bai=$bai; shi=$shi; ge=$ge }
}

function Get-PosFreq($d) {
    $bai = @{}; $shi = @{}; $ge = @{}
    for ($i=0;$i -lt 10;$i++) { $bai[$i]=0; $shi[$i]=0; $ge[$i]=0 }
    $n = $d.Count
    $start = [Math]::Max(0, $n-50)
    for ($i=$start; $i -lt $n; $i++) {
        $bai[$d[$i].n[0]]++
        $shi[$d[$i].n[1]]++
        $ge[$d[$i].n[2]]++
    }
    return @{ bai=$bai; shi=$shi; ge=$ge }
}

function Get-TransCounts($d) {
    $bai = @{}; $shi = @{}; $ge = @{}
    for ($i=0;$i -lt 10;$i++) {
        $bai[$i] = @{}; $shi[$i] = @{}; $ge[$i] = @{}
        for ($j=0;$j -lt 10;$j++) { $bai[$i][$j]=0; $shi[$i][$j]=0; $ge[$i][$j]=0 }
    }
    for ($i=1; $i -lt $d.Count; $i++) {
        $bai[$d[$i-1].n[0]][$d[$i].n[0]]++
        $shi[$d[$i-1].n[1]][$d[$i].n[1]]++
        $ge[$d[$i-1].n[2]][$d[$i].n[2]]++
    }
    return @{ bai=$bai; shi=$shi; ge=$ge }
}

function Get-HotCold($d) {
    $baiHot = @{}; $shiHot = @{}; $geHot = @{}
    $baiCold = @{}; $shiCold = @{}; $geCold = @{}
    for ($i=0;$i -lt 10;$i++) { $baiHot[$i]=0; $shiHot[$i]=0; $geHot[$i]=0; $baiCold[$i]=0; $shiCold[$i]=0; $geCold[$i]=0 }
    $n = $d.Count
    $recent = [Math]::Max(0, $n-20)
    
    $recentBai = @{}; $recentShi = @{}; $recentGe = @{}
    for ($i=0;$i -lt 10;$i++) { $recentBai[$i]=0; $recentShi[$i]=0; $recentGe[$i]=0 }
    for ($i=$recent; $i -lt $n; $i++) {
        $recentBai[$d[$i].n[0]]++
        $recentShi[$d[$i].n[1]]++
        $recentGe[$d[$i].n[2]]++
    }
    
    for ($i=0;$i -lt 10;$i++) {
        if ($recentBai[$i] -ge 2) { $baiHot[$i]=1 } else { $baiCold[$i]=1 }
        if ($recentShi[$i] -ge 2) { $shiHot[$i]=1 } else { $shiCold[$i]=1 }
        if ($recentGe[$i] -ge 2) { $geHot[$i]=1 } else { $geCold[$i]=1 }
    }
    return @{ bai=@{hot=$baiHot;cold=$baiCold}; shi=@{hot=$shiHot;cold=$shiCold}; ge=@{hot=$geHot;cold=$geCold} }
}

# Test different window sizes on the last 100 periods
Write-Output "=== ADAPTIVE WINDOW BACKTEST ==="
Write-Output ""

$testN = 100
$windows = @(30, 50, 75, 100, 150, 200, 300)
$results = @{}

foreach ($w in $windows) {
    $correct = 0
    $total = 0
    $startIdx = [Math]::Max(0, $data.Count - $testN - $w)
    
    for ($t = [Math]::Max($w, $data.Count - $testN); $t -lt $data.Count; $t++) {
        $trainStart = [Math]::Max(0, $t - $w)
        $trainData = $data[$trainStart..($t-1)]
        $actual = $data[$t].n
        
        $posScores = @(@{}, @{}, @{})
        for ($p=0;$p -lt 3;$p++) {
            for ($d=0;$d -lt 10;$d++) { $posScores[$p][$d] = 0 }
        }
        
        for ($d=0;$d -lt 10;$d++) {
            $posScores[0][$d] = Score $trainData $d $actual[1] $actual[2]
            $posScores[1][$d] = Score $trainData $actual[0] $d $actual[2]
            $posScores[2][$d] = Score $trainData $actual[0] $actual[1] $d
        }
        
        $predBai = ($posScores[0].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        $predShi = ($posScores[1].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        $predGe = ($posScores[2].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
        
        if ($predBai -eq $actual[0]) { $correct++ }
        $total++
    }
    
    $acc = [math]::Round($correct/$total*100, 1)
    $results[$w] = $acc
    Write-Output "  Window=$w : $correct / $total = $acc%"
}

Write-Output ""
Write-Output "=== DYNAMIC ADAPTIVE ==="
# For each test period, pick the window that would have performed best recently
$correct = 0
$total = 0
$windowHistory = @(0,0,0,0,0,0,0)

for ($t = [Math]::Max(200, $data.Count - $testN); $t -lt $data.Count; $t++) {
    # Evaluate each window on the last 20 periods
    $bestW = 100
    $bestAcc = 0
    
    foreach ($w in $windows) {
        if ($t - $w - 20 -lt 0) { continue }
        $wc = 0
        $wt = 0
        for ($v = $t-20; $v -lt $t; $v++) {
            if ($v - $w -lt 0) { continue }
            $trainData = $data[($v-$w)..($v-1)]
            $actual = $data[$v].n
            
            $posScores = @(@{}, @{}, @{})
            for ($p=0;$p -lt 3;$p++) {
                for ($d=0;$d -lt 10;$d++) { $posScores[$p][$d] = 0 }
            }
            for ($d=0;$d -lt 10;$d++) {
                $posScores[0][$d] = Score $trainData $d $actual[1] $actual[2]
                $posScores[1][$d] = Score $trainData $actual[0] $d $actual[2]
                $posScores[2][$d] = Score $trainData $actual[0] $actual[1] $d
            }
            $predBai = ($posScores[0].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
            $predShi = ($posScores[1].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
            $predGe = ($posScores[2].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
            
            if ($predBai -eq $actual[0]) { $wc++ }
            $wt++
        }
        if ($wt -gt 0 -and $wc/$wt -gt $bestAcc) {
            $bestAcc = $wc/$wt
            $bestW = $w
        }
    }
    
    # Use best window to predict
    $trainData = $data[($t-$bestW)..($t-1)]
    $actual = $data[$t].n
    
    $posScores = @(@{}, @{}, @{})
    for ($p=0;$p -lt 3;$p++) {
        for ($d=0;$d -lt 10;$d++) { $posScores[$p][$d] = 0 }
    }
    for ($d=0;$d -lt 10;$d++) {
        $posScores[0][$d] = Score $trainData $d $actual[1] $actual[2]
        $posScores[1][$d] = Score $trainData $actual[0] $d $actual[2]
        $posScores[2][$d] = Score $trainData $actual[0] $actual[1] $d
    }
    $predBai = ($posScores[0].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
    $predShi = ($posScores[1].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
    $predGe = ($posScores[2].GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
    
    if ($predBai -eq $actual[0]) { $correct++ }
    $total++
}

$acc = [math]::Round($correct/$total*100, 1)
Write-Output "  Dynamic: $correct / $total = $acc%"
Write-Output ""

# Find best window
$bestWindow = $results.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1
Write-Output "Best fixed window: $($bestWindow.Key) = $($bestWindow.Value)%"
Write-Output ""
Write-Output "=== PREDICTION WITH BEST WINDOW ==="

# Use best window for actual prediction
$bestW = $bestWindow.Key
$trainData = $data[($data.Count-$bestW)..($data.Count-1)]
$scores = @{bai=@{};shi=@{};ge=@{}}
for ($i=0;$i -lt 10;$i++) { $scores.bai[$i]=0; $scores.shi[$i]=0; $scores.ge[$i]=0 }

$fc = Get-FeatureCounts $trainData
$pf = Get-PosFreq $trainData
$tc = Get-TransCounts $trainData
$hc = Get-HotCold $trainData
$last = $trainData[-1].n
$w = @{ freq=0.2; trans=0.78; hot=0.7; cold=0.15; posfreq=0.55 }

for ($d=0;$d -lt 10;$d++) {
    $scores.bai[$d] = $w.freq*$fc.bai[$d] + $w.posfreq*$pf.bai[$d] + $w.trans*$tc.bai[$last[0]][$d] + $w.hot*$hc.bai.hot[$d] + $w.cold*$hc.bai.cold[$d]
    $scores.shi[$d] = $w.freq*$fc.shi[$d] + $w.posfreq*$pf.shi[$d] + $w.trans*$tc.shi[$last[1]][$d] + $w.hot*$hc.shi.hot[$d] + $w.cold*$hc.shi.cold[$d]
    $scores.ge[$d] = $w.freq*$fc.ge[$d] + $w.posfreq*$pf.ge[$d] + $w.trans*$tc.ge[$last[2]][$d] + $w.hot*$hc.ge.hot[$d] + $w.cold*$hc.ge.cold[$d]
}

Write-Output "Best window: $bestW periods"
Write-Output "Last digit: $($last[0]) $($last[1]) $($last[2])"
Write-Output ""
Write-Output "Position scores:"
Write-Output "  Bai: $(($scores.bai.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key):$([math]::Round($_.Value,2))" }) -join ', ')"
Write-Output "  Shi: $(($scores.shi.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key):$([math]::Round($_.Value,2))" }) -join ', ')"
Write-Output "  Ge: $(($scores.ge.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key):$([math]::Round($_.Value,2))" }) -join ', ')"

$topBai = $scores.bai.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
$topShi = $scores.shi.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
$topGe = $scores.ge.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5

Write-Output ""
Write-Output "===== 5 Straight Picks ====="
$count = 1
foreach ($b in $topBai) {
    foreach ($s in $topShi) {
        foreach ($g in $topGe) {
            if ($count -le 5) {
                $combo = "$($b.Key)$($s.Key)$($g.Key)"
                $sum = $b.Key + $s.Key + $g.Key
                Write-Output "$count. $combo (sum=$sum)"
                $count++
            }
        }
    }
}
