# 玄学+数据联合分析系统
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

Write-Output "=== 玄学+数据联合分析 ==="
Write-Output "Data: $total periods"
Write-Output ""

# === 1. 五行分析 ===
Write-Output "===== 1. 五行分布 ====="

# 五行对照表
$wuXing = @{
    1 = "水"; 6 = "水"
    2 = "火"; 7 = "火"
    3 = "木"; 8 = "木"
    4 = "金"; 9 = "金"
    5 = "土"; 0 = "土"
}

# 五行相生
$sheng = @{
    "木" = "火"; "火" = "土"; "土" = "金"; "金" = "水"; "水" = "木"
}

# 五行相克
$ke = @{
    "木" = "土"; "土" = "水"; "水" = "火"; "火" = "金"; "金" = "木"
}

# 统计每期五行组合
$wuXingCombos = @()
for ($i = 0; $i -lt $total; $i++) {
    $wx = @($wuXing[$data[$i].n[0]], $wuXing[$data[$i].n[1]], $wuXing[$data[$i].n[2]])
    $wuXingCombos += $wx -join ""
}

# 五行组合频率
$wxComboFreq = @{}
foreach ($combo in $wuXingCombos) {
    if (-not $wxComboFreq.ContainsKey($combo)) { $wxComboFreq[$combo] = 0 }
    $wxComboFreq[$combo]++
}
$topWxCombo = $wxComboFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10
Write-Output "五行组合TOP10:"
foreach ($c in $topWxCombo) {
    $pct = [math]::Round($c.Value / $total * 100, 1)
    Write-Output "  $($c.Key): $($c.Value)x ($pct%)"
}
Write-Output ""

# 五行相生相克分析
$shengCount = 0; $keCount = 0; $pingCount = 0
for ($i = 0; $i -lt $total; $i++) {
    $wx1 = $wuXing[$data[$i].n[0]]
    $wx2 = $wuXing[$data[$i].n[1]]
    $wx3 = $wuXing[$data[$i].n[2]]
    
    # Check if any pair is相生 or相克
    $hasSheng = ($sheng[$wx1] -eq $wx2) -or ($sheng[$wx2] -eq $wx3) -or ($sheng[$wx1] -eq $wx3)
    $hasKe = ($ke[$wx1] -eq $wx2) -or ($ke[$wx2] -eq $wx3) -or ($ke[$wx1] -eq $wx3)
    
    if ($hasSheng) { $shengCount++ }
    if ($hasKe) { $keCount++ }
    if (-not $hasSheng -and -not $hasKe) { $pingCount++ }
}
Write-Output "五行关系:"
Write-Output "  有相生: $shengCount / $total = $([math]::Round($shengCount/$total*100,1))%"
Write-Output "  有相克: $keCount / $total = $([math]::Round($keCount/$total*100,1))%"
Write-Output "  平和: $pingCount / $total = $([math]::Round($pingCount/$total*100,1))%"
Write-Output ""

# === 2. 阴阳分析 ===
Write-Output "===== 2. 阴阳分布 ====="
$yinYangCombos = @()
for ($i = 0; $i -lt $total; $i++) {
    $yy = @()
    for ($j = 0; $j -lt 3; $j++) {
        $yy += if ($data[$i].n[$j] % 2 -eq 1) { "阳" } else { "阴" }
    }
    $yinYangCombos += $yy -join ""
}

$yyComboFreq = @{}
foreach ($combo in $yinYangCombos) {
    if (-not $yyComboFreq.ContainsKey($combo)) { $yyComboFreq[$combo] = 0 }
    $yyComboFreq[$combo]++
}
$topYyCombo = $yyComboFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8
Write-Output "阴阳组合TOP8:"
foreach ($c in $topYyCombo) {
    $pct = [math]::Round($c.Value / $total * 100, 1)
    Write-Output "  $($c.Key): $($c.Value)x ($pct%)"
}
Write-Output ""

# === 3. 洛书九宫分析 ===
Write-Output "===== 3. 洛书九宫 ====="
# 洛书布局:
# 4 9 2
# 3 5 7
# 8 1 6
$luoShu = @{
    4 = @(0,0); 9 = @(0,1); 2 = @(0,2)
    3 = @(1,0); 5 = @(1,1); 7 = @(1,2)
    8 = @(2,0); 1 = @(2,1); 6 = @(2,2)
    0 = @(1,1)  # 0居中
}

# 分析每期数字在洛书中的位置关系
$luoShuPatterns = @()
for ($i = 0; $i -lt $total; $i++) {
    $positions = @()
    for ($j = 0; $j -lt 3; $j++) {
        $positions += $luoShu[$data[$i].n[$j]]
    }
    # Calculate Manhattan distances between positions
    $dist01 = [math]::Abs($positions[0][0]-$positions[1][0]) + [math]::Abs($positions[0][1]-$positions[1][1])
    $dist12 = [math]::Abs($positions[1][0]-$positions[2][0]) + [math]::Abs($positions[1][1]-$positions[2][1])
    $dist02 = [math]::Abs($positions[0][0]-$positions[2][0]) + [math]::Abs($positions[0][1]-$positions[2][1])
    $luoShuPatterns += "$dist01-$dist12-$dist02"
}

$lsFreq = @{}
foreach ($p in $luoShuPatterns) {
    if (-not $lsFreq.ContainsKey($p)) { $lsFreq[$p] = 0 }
    $lsFreq[$p]++
}
$topLs = $lsFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8
Write-Output "洛书距离模式TOP8:"
foreach ($l in $topLs) {
    $pct = [math]::Round($l.Value / $total * 100, 1)
    Write-Output "  $($l.Key): $($l.Value)x ($pct%)"
}
Write-Output ""

# === 4. 天干分析 ===
Write-Output "===== 4. 天干分析 ====="
$tianGan = @{0="癸";1="甲";2="乙";3="丙";4="丁";5="戊";6="己";7="庚";8="辛";9="壬"}

$ganCombos = @()
for ($i = 0; $i -lt $total; $i++) {
    $gans = @($tianGan[$data[$i].n[0]], $tianGan[$data[$i].n[1]], $tianGan[$data[$i].n[2]])
    $ganCombos += $gans -join ""
}

$ganFreq = @{}
foreach ($g in $ganCombos) {
    if (-not $ganFreq.ContainsKey($g)) { $ganFreq[$g] = 0 }
    $ganFreq[$g]++
}
$topGan = $ganFreq.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
Write-Output "天干组合TOP5:"
foreach ($g in $topGan) {
    Write-Output "  $($g.Key): $($g.Value)x"
}
Write-Output ""

# === 5. 数字能量学分析 ===
Write-Output "===== 5. 数字能量学 ====="
# 天医: 13,31,68,86,49,94,27,72
# 延年: 19,91,78,87,34,43,26,62
# 生气: 14,41,67,76,39,93,28,82
# 伏位: 11,22,33,44,55,66,77,88,99,00
# 绝命: 12,21,69,96,48,84,37,73
# 五鬼: 18,81,97,79,36,63,24,42
# 六煞: 16,61,47,74,38,83,29,92
# 祸害: 17,71,89,98,46,64,23,32

$nengLiang = @{
    "天医" = @("13","31","68","86","49","94","27","72")
    "延年" = @("19","91","78","87","34","43","26","62")
    "生气" = @("14","41","67","76","39","93","28","82")
    "伏位" = @("11","22","33","44","55","66","77","88","99","00")
    "绝命" = @("12","21","69","96","48","84","37","73")
    "五鬼" = @("18","81","97","79","36","63","24","42")
    "六煞" = @("16","61","47","74","38","83","29","92")
    "祸害" = @("17","71","89","98","46","64","23","32")
}

# 统计每期包含的能量组合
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

Write-Output "能量组合出现频率:"
$sortedEnergy = $energyCount.GetEnumerator() | Sort-Object Value -Descending
foreach ($e in $sortedEnergy) {
    $pct = [math]::Round($e.Value / $total * 100, 1)
    Write-Output "  $($e.Key): $($e.Value)x ($pct%)"
}
Write-Output ""

# === 6. 当前期玄学分析 ===
Write-Output "===== 6. 当前期玄学分析 ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

# 五行
$wx = @($wuXing[$last.n[0]], $wuXing[$last.n[1]], $wuXing[$last.n[2]])
Write-Output "五行: $($wx -join ' ')"

# 阴阳
$yy = @()
for ($j = 0; $j -lt 3; $j++) { $yy += if ($last.n[$j] % 2 -eq 1) { "阳" } else { "阴" } }
Write-Output "阴阳: $($yy -join ' ')"

# 天干
$gans = @($tianGan[$last.n[0]], $tianGan[$last.n[1]], $tianGan[$last.n[2]])
Write-Output "天干: $($gans -join ' ')"

# 洛书位置
$positions = @()
for ($j = 0; $j -lt 3; $j++) { $positions += $luoShu[$last.n[$j]] }
Write-Output "洛书位置: $(($positions | ForEach-Object { "($($_[0]),$($_[1]))" }) -join ' ')"

Write-Output ""

# === 7. 玄学预测 ===
Write-Output "===== 7. 玄学预测 ====="

# 基于五行相生：下期五行应该与当前相生
$lastWx = $wuXing[$last.n[2]]  # 个位五行
$nextWx = $sheng[$lastWx]  # 相生的五行
Write-Output "个位五行=$lastWx, 相生=$nextWx"
$nextNums = @()
foreach ($n in @(0,1,2,3,4,5,6,7,8,9)) {
    if ($wuXing[$n] -eq $nextWx) { $nextNums += $n }
}
Write-Output "  相生数字: $($nextNums -join ',')"

# 基于阴阳：下期阴阳应该平衡
$yangCount = ($yy | Where-Object { $_ -eq "阳" }).Count
$yinCount = 3 - $yangCount
Write-Output "当前阴阳: $yangCount阳$yinCount阴"
if ($yangCount -gt $yinCount) {
    Write-Output "  下期偏阴: 推荐偶数"
} else {
    Write-Output "  下期偏阳: 推荐奇数"
}

# 基于洛书：下期数字应该在相邻宫位
Write-Output "洛书相邻宫位推荐:"
for ($j = 0; $j -lt 3; $j++) {
    $pos = $positions[$j]
    $neighbors = @()
    for ($dx = -1; $dx -le 1; $dx++) {
        for ($dy = -1; $dy -le 1; $dy++) {
            if ($dx -eq 0 -and $dy -eq 0) { continue }
            $nx = $pos[0] + $dx; $ny = $pos[1] + $dy
            if ($nx -ge 0 -and $nx -le 2 -and $ny -ge 0 -and $ny -le 2) {
                # Find number at this position
                foreach ($num in $luoShu.Keys) {
                    if ($luoShu[$num][0] -eq $nx -and $luoShu[$num][1] -eq $ny) {
                        $neighbors += $num
                    }
                }
            }
        }
    }
    $posName = @("百","十","个")[$j]
    Write-Output "  $($posName)位$($last.n[$j])邻居: $($neighbors -join ',')"
}
