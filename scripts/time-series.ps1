# 时间序列分析预测 - 凉夏进化版9.0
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

$posNames = @("Bai","Shi","Ge")

Write-Output "=== TIME SERIES ANALYSIS PREDICTION ==="
Write-Output ""

# === 1. MOVING AVERAGE ===
Write-Output "===== 1. MOVING AVERAGE ====="
# Calculate moving averages for each position
$window = 5

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn moving average (window=$window):"
    
    $ma = @()
    for ($i = $window; $i -lt $total; $i++) {
        $sum = 0
        for ($j = 0; $j -lt $window; $j++) {
            $sum += $data[$i-$j].n[$pos]
        }
        $ma += [math]::Round($sum / $window, 1)
    }
    
    $lastMA = $ma[$ma.Count-1]
    Write-Output ("  Last MA: {0}" -f $lastMA)
    
    # Predict next value based on MA trend
    if ($ma.Count -ge 2) {
        $maTrend = $ma[$ma.Count-1] - $ma[$ma.Count-2]
        Write-Output ("  MA trend: {0}" -f $maTrend)
    }
}
Write-Output ""

# === 2. EXPONENTIAL SMOOTHING ===
Write-Output "===== 2. EXPONENTIAL SMOOTHING ====="
# Simple exponential smoothing
$alpha = 0.3  # Smoothing factor

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn exponential smoothing (alpha=$alpha):"
    
    $es = $data[0].n[$pos]
    for ($i = 1; $i -lt $total; $i++) {
        $es = $alpha * $data[$i].n[$pos] + (1 - $alpha) * $es
    }
    
    $lastES = [math]::Round($es, 1)
    Write-Output ("  Last ES: {0}" -f $lastES)
}
Write-Output ""

# === 3. DIFFERENCE ANALYSIS ===
Write-Output "===== 3. DIFFERENCE ANALYSIS ====="
# Calculate differences between consecutive periods
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn difference analysis:"
    
    $diffs = @()
    for ($i = 1; $i -lt $total; $i++) {
        $diffs += ($data[$i].n[$pos] - $data[$i-1].n[$pos])
    }
    
    # Calculate statistics
    $avgDiff = [math]::Round(($diffs | Measure-Object -Average).Average, 2)
    $stdDiff = [math]::Round(($diffs | Measure-Object -StandardDeviation).StandardDeviation, 2)
    
    Write-Output ("  Avg diff: {0}" -f $avgDiff)
    Write-Output ("  Std diff: {0}" -f $stdDiff)
    
    # Last difference
    $lastDiff = $diffs[$diffs.Count-1]
    Write-Output ("  Last diff: {0}" -f $lastDiff)
}
Write-Output ""

# === 4. AUTOCORRELATION ===
Write-Output "===== 4. AUTOCORRELATION ====="
# Calculate autocorrelation for each position
$lag = 5

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn autocorrelation (lag=$lag):"
    
    $values = @()
    for ($i = 0; $i -lt $total; $i++) {
        $values += $data[$i].n[$pos]
    }
    
    # Calculate mean
    $mean = ($values | Measure-Object -Average).Average
    
    # Calculate autocorrelation
    $numerator = 0
    $denominator = 0
    for ($i = $lag; $i -lt $total; $i++) {
        $numerator += ($values[$i] - $mean) * ($values[$i-$lag] - $mean)
        $denominator += [math]::Pow($values[$i] - $mean, 2)
    }
    
    if ($denominator -gt 0) {
        $autocorr = [math]::Round($numerator / $denominator, 3)
        Write-Output ("  Autocorrelation: {0}" -f $autocorr)
    }
}
Write-Output ""

# === 5. SEASONALITY DETECTION ===
Write-Output "===== 5. SEASONALITY DETECTION ====="
# Check if there's any periodicity in the data
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "$pn seasonality detection:"
    
    # Check for patterns of different lengths
    for ($period = 2; $period -le 10; $period++) {
        $matches = 0
        $totalChecks = 0
        
        for ($i = $period; $i -lt $total; $i++) {
            if ($data[$i].n[$pos] -eq $data[$i-$period].n[$pos]) {
                $matches++
            }
            $totalChecks++
        }
        
        if ($totalChecks -gt 0) {
            $matchRate = [math]::Round($matches / $totalChecks * 100, 1)
            if ($matchRate -gt 15) {  # More than random (10%)
                Write-Output ("  Period {0}: {1}% match" -f $period, $matchRate)
            }
        }
    }
}
Write-Output ""

# === 6. BACKTEST WITH TIME SERIES ===
Write-Output "===== 6. BACKTEST WITH TIME SERIES ==="
$correct = 0
$totalTests = 0
$minHistory = 30

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        # Use exponential smoothing prediction
        $es = $hist[0].n[$pos]
        for ($i = 1; $i -lt $histTotal; $i++) {
            $es = $alpha * $hist[$i].n[$pos] + (1 - $alpha) * $es
        }
        
        $predNum = [math]::Round($es) % 10
        $actualNum = $actual.n[$pos]
        
        $totalTests++
        if ($predNum -eq $actualNum) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (exponential smoothing): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 7. CURRENT PREDICTION ===
Write-Output "===== 7. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "Time series predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    
    # Moving average
    $sum = 0
    for ($j = 0; $j -lt $window; $j++) {
        $sum += $data[$total-1-$j].n[$pos]
    }
    $ma = [math]::Round($sum / $window)
    
    # Exponential smoothing
    $es = $data[0].n[$pos]
    for ($i = 1; $i -lt $total; $i++) {
        $es = $alpha * $data[$i].n[$pos] + (1 - $alpha) * $es
    }
    $es = [math]::Round($es)
    
    # Last difference
    $lastDiff = $data[$total-1].n[$pos] - $data[$total-2].n[$pos]
    
    # Predict based on last value + average difference
    $avgDiff = 0
    for ($i = 1; $i -lt $total; $i++) {
        $avgDiff += ($data[$i].n[$pos] - $data[$i-1].n[$pos])
    }
    $avgDiff = [math]::Round($avgDiff / ($total-1))
    
    $predDiff = ($last.n[$pos] + $avgDiff) % 10
    if ($predDiff -lt 0) { $predDiff += 10 }
    
    Write-Output ("  {0}: MA={1}, ES={2}, DiffPred={3}" -f $pn, $ma, $es, $predDiff)
}
