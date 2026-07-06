# Metaphysics + Data Analysis System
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

Write-Output "=== Metaphysics Analysis ==="
Write-Output "Data: $total periods"
Write-Output ""

# Five Elements (Wu Xing)
$wuXing = @{1="Shui";6="Shui";2="Huo";7="Huo";3="Mu";8="Mu";4="Jin";9="Jin";5="Tu";0="Tu"}
$sheng = @{"Mu"="Huo";"Huo"="Tu";"Tu"="Jin";"Jin"="Shui";"Shui"="Mu"}
$ke = @{"Mu"="Tu";"Tu"="Shui";"Shui"="Huo";"Huo"="Jin";"Jin"="Mu"}

# 1. Wu Xing Combo Analysis
Write-Output "===== 1. Five Elements Combos ====="
$wxComboFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $wx = "$($wuXing[$data[$i].n[0]])$($wuXing[$data[$i].n[1]])$($wuXing[$data[$i].n[2]])"
    if (-not $wxComboFreq.ContainsKey($wx)) { $wxComboFreq[$wx] = 0 }
    $wxComboFreq[$wx]++
}
$topWx = $wxComboFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
foreach ($c in $topWx) {
    $pct = [math]::Round($c.Value / $total * 100, 1)
    Write-Output "  $($c.Key): $($c.Value)x ($pct%)"
}
Write-Output ""

# 2. Yin-Yang Analysis
Write-Output "===== 2. Yin-Yang Combos ====="
$yyComboFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $yy = ""
    for ($j = 0; $j -lt 3; $j++) {
        $yy += if ($data[$i].n[$j] % 2 -eq 1) { "Y" } else { "X" }
    }
    if (-not $yyComboFreq.ContainsKey($yy)) { $yyComboFreq[$yy] = 0 }
    $yyComboFreq[$yy]++
}
$topYy = $yyComboFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8
foreach ($c in $topYy) {
    $pct = [math]::Round($c.Value / $total * 100, 1)
    Write-Output "  $($c.Key): $($c.Value)x ($pct%)"
}
Write-Output ""

# 3. Luo Shu (Lo Shu Square) Analysis
Write-Output "===== 3. Luo Shu ====="
$luoShu = @{
    4=@(0,0);9=@(0,1);2=@(0,2)
    3=@(1,0);5=@(1,1);7=@(1,2)
    8=@(2,0);1=@(2,1);6=@(2,2)
    0=@(1,1)
}

$lsPatternFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $p0 = $luoShu[$data[$i].n[0]]
    $p1 = $luoShu[$data[$i].n[1]]
    $p2 = $luoShu[$data[$i].n[2]]
    $d01 = [math]::Abs($p0[0]-$p1[0]) + [math]::Abs($p0[1]-$p1[1])
    $d12 = [math]::Abs($p1[0]-$p2[0]) + [math]::Abs($p1[1]-$p2[1])
    $d02 = [math]::Abs($p0[0]-$p2[0]) + [math]::Abs($p0[1]-$p2[1])
    $key = "$d01-$d12-$d02"
    if (-not $lsPatternFreq.ContainsKey($key)) { $lsPatternFreq[$key] = 0 }
    $lsPatternFreq[$key]++
}
$topLs = $lsPatternFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8
foreach ($l in $topLs) {
    $pct = [math]::Round($l.Value / $total * 100, 1)
    Write-Output "  $($l.Key): $($l.Value)x ($pct%)"
}
Write-Output ""

# 4. Tian Gan Analysis
Write-Output "===== 4. Tian Gan ====="
$tianGan = @{0="Gui";1="Jia";2="Yi";3="Bing";4="Ding";5="Wu";6="Ji";7="Geng";8="Xin";9="Ren"}
$ganFreq = @{}
for ($i = 0; $i -lt $total; $i++) {
    $g = "$($tianGan[$data[$i].n[0]])$($tianGan[$data[$i].n[1]])$($tianGan[$data[$i].n[2]])"
    if (-not $ganFreq.ContainsKey($g)) { $ganFreq[$g] = 0 }
    $ganFreq[$g]++
}
$topGan = $ganFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
foreach ($g in $topGan) {
    Write-Output "  $($g.Key): $($g.Value)x"
}
Write-Output ""

# 5. Energy Numbers (Neng Liang Xue)
Write-Output "===== 5. Energy Numbers ====="
$nengLiang = @{
    "TianYi" = @("13","31","68","86","49","94","27","72")
    "YanNian" = @("19","91","78","87","34","43","26","62")
    "ShengQi" = @("14","41","67","76","39","93","28","82")
    "FuWei" = @("11","22","33","44","55","66","77","88","99","00")
    "JueMing" = @("12","21","69","96","48","84","37","73")
    "WuGui" = @("18","81","97","79","36","63","24","42")
    "LiuSha" = @("16","61","47","74","38","83","29","92")
    "HuoHai" = @("17","71","89","98","46","64","23","32")
}

$energyCount = @{}
foreach ($name in $nengLiang.Keys) { $energyCount[$name] = 0 }

for ($i = 0; $i -lt $total; $i++) {
    $numStr = "$($data[$i].n[0])$($data[$i].n[1])$($data[$i].n[2])"
    foreach ($name in $nengLiang.Keys) {
        foreach ($pair in $nengLiang[$name]) {
            if ($numStr -match $pair) {
                $energyCount[$name]++
                break
            }
        }
    }
}

$sortedEnergy = $energyCount.GetEnumerator() | Sort-Object Value -Descending
foreach ($e in $sortedEnergy) {
    $pct = [math]::Round($e.Value / $total * 100, 1)
    Write-Output "  $($e.Key): $($e.Value)x ($pct%)"
}
Write-Output ""

# 6. Current Period Analysis
Write-Output "===== 6. Current Period ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

$wx = @($wuXing[$last.n[0]], $wuXing[$last.n[1]], $wuXing[$last.n[2]])
Write-Output "WuXing: $($wx -join ' ')"

$yy = @()
for ($j = 0; $j -lt 3; $j++) { $yy += if ($last.n[$j] % 2 -eq 1) { "Yang" } else { "Yin" } }
Write-Output "YinYang: $($yy -join ' ')"

$gans = @($tianGan[$last.n[0]], $tianGan[$last.n[1]], $tianGan[$last.n[2]])
Write-Output "TianGan: $($gans -join ' ')"

Write-Output ""

# 7. Metaphysics Prediction
Write-Output "===== 7. Metaphysics Prediction ====="

# Based on Wu Xing Sheng: next should be相生
$lastWxGe = $wuXing[$last.n[2]]
$nextWx = $sheng[$lastWxGe]
Write-Output "Ge WuXing=$lastWxGe, Sheng=$nextWx"
$nextNums = @()
foreach ($n in @(0,1,2,3,4,5,6,7,8,9)) {
    if ($wuXing[$n] -eq $nextWx) { $nextNums += $n }
}
Write-Output "  Sheng numbers: $($nextNums -join ',')"

# Based on Yin-Yang balance
$yangCount = ($yy | Where-Object { $_ -eq "Yang" }).Count
Write-Output "Current: $yangCount Yang, $(3-$yangCount) Yin"
if ($yangCount -gt 1) {
    Write-Output "  Next: lean Yin (even numbers)"
} else {
    Write-Output "  Next: lean Yang (odd numbers)"
}

# Based on Luo Shu neighbors
Write-Output "Luo Shu neighbors:"
$posNames = @("Bai","Shi","Ge")
for ($j = 0; $j -lt 3; $j++) {
    $pos = $luoShu[$last.n[$j]]
    $neighbors = @()
    for ($dx = -1; $dx -le 1; $dx++) {
        for ($dy = -1; $dy -le 1; $dy++) {
            if ($dx -eq 0 -and $dy -eq 0) { continue }
            $nx = $pos[0] + $dx; $ny = $pos[1] + $dy
            if ($nx -ge 0 -and $nx -le 2 -and $ny -ge 0 -and $ny -le 2) {
                foreach ($num in $luoShu.Keys) {
                    if ($luoShu[$num][0] -eq $nx -and $luoShu[$num][1] -eq $ny) {
                        $neighbors += $num
                    }
                }
            }
        }
    }
    Write-Output "  $($posNames[$j])=$($last.n[$j]) neighbors: $($neighbors -join ',')"
}
Write-Output ""

# 8. Combined Prediction
Write-Output "===== 8. Combined Prediction ====="
Write-Output "WuXing Sheng numbers: $($nextNums -join ',')"
Write-Output "YinYang: lean $(if ($yangCount -gt 1) { 'Yin(even)' } else { 'Yang(odd)' })"

# Find numbers that satisfy both conditions
$validNums = @()
foreach ($n in $nextNums) {
    if ($yangCount -gt 1 -and $n % 2 -eq 0) { $validNums += $n }
    elseif ($yangCount -le 1 -and $n % 2 -eq 1) { $validNums += $n }
}
Write-Output "Valid numbers (WuXing+YinYang): $($validNums -join ',')"
