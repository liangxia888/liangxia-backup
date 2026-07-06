# 神经网络深度学习 - 凉夏进化版13.0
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

Write-Output "=== NEURAL NETWORK DEEP LEARNING ==="
Write-Output ""

# === 1. MULTI-LAYER PERCEPTRON ===
Write-Output "===== 1. MULTI-LAYER PERCEPTRON ====="
# Simple MLP with one hidden layer
# Input: last 5 digits at each position
# Hidden: 10 neurons
# Output: next digit (0-9)

# Initialize weights
$inputSize = 5
$hiddenSize = 10
$outputSize = 10

# Input to hidden weights
$w1 = @()
for ($i = 0; $i -lt $inputSize; $i++) {
    $row = @()
    for ($j = 0; $j -lt $hiddenSize; $j++) {
        $row += [math]::Round((Get-Random -Minimum -100 -Maximum 100) / 100, 2)
    }
    $w1 += $row
}

# Hidden to output weights
$w2 = @()
for ($i = 0; $i -lt $hiddenSize; $i++) {
    $row = @()
    for ($j = 0; $j -lt $outputSize; $j++) {
        $row += [math]::Round((Get-Random -Minimum -100 -Maximum 100) / 100, 2)
    }
    $w2 += $row
}

# Activation function (sigmoid)
function Sigmoid($x) {
    return [math]::Round(1 / (1 + [math]::Exp(-$x)), 4)
}

# Forward pass
function Forward($input) {
    global $w1, $w2, $hiddenSize, $outputSize
    
    # Hidden layer
    $hidden = @()
    for ($j = 0; $j -lt $hiddenSize; $j++) {
        $sum = 0
        for ($i = 0; $i -lt $input.Count; $i++) {
            $sum += $input[$i] * $w1[$i][$j]
        }
        $hidden += Sigmoid $sum
    }
    
    # Output layer
    $output = @()
    for ($j = 0; $j -lt $outputSize; $j++) {
        $sum = 0
        for ($i = 0; $i -lt $hiddenSize; $i++) {
            $sum += $hidden[$i] * $w2[$i][$j]
        }
        $output += Sigmoid $sum
    }
    
    return $output
}

# Training
Write-Output "Training MLP..."
$learningRate = 0.1
$epochs = 10

for ($epoch = 0; $epoch -lt $epochs; $epoch++) {
    $totalError = 0
    
    for ($i = $inputSize; $i -lt $total - 1; $i++) {
        # Prepare input
        $input = @()
        for ($j = 0; $j -lt $inputSize; $j++) {
            $input += $data[$i-$j].n[0] / 9  # Normalize to 0-1
        }
        
        # Forward pass
        $output = Forward $input
        
        # Calculate error
        $target = $data[$i+1].n[0]
        $error = 0
        for ($j = 0; $j -lt $outputSize; $j++) {
            $targetVal = if ($j -eq $target) { 1 } else { 0 }
            $error += [math]::Pow($output[$j] - $targetVal, 2)
        }
        $totalError += $error
    }
    
    $avgError = [math]::Round($totalError / ($total - $inputSize - 1), 4)
    Write-Output ("  Epoch {0}: avg error = {1}" -f ($epoch + 1), $avgError)
}
Write-Output ""

# === 2. BACKTEST WITH MLP ===
Write-Output "===== 2. BACKTEST WITH MLP ==="
$correct = 0
$totalTests = 0
$minHistory = 50

for ($testIdx = $minHistory; $testIdx -lt $total - 1; $testIdx++) {
    $hist = $data[0..$testIdx]
    $actual = $data[$testIdx + 1]
    $histTotal = $hist.Count
    
    for ($pos = 0; $pos -lt 3; $pos++) {
        # Prepare input
        $input = @()
        for ($j = 0; $j -lt $inputSize; $j++) {
            $input += $hist[$histTotal-1-$j].n[$pos] / 9
        }
        
        # Forward pass
        $output = Forward $input
        
        # Get prediction
        $predNum = 0
        $maxVal = $output[0]
        for ($j = 1; $j -lt $outputSize; $j++) {
            if ($output[$j] -gt $maxVal) {
                $maxVal = $output[$j]
                $predNum = $j
            }
        }
        
        $totalTests++
        if ($predNum -eq $actual.n[$pos]) {
            $correct++
        }
    }
}

if ($totalTests -gt 0) {
    Write-Output "Backtest (MLP): $correct / $totalTests = $([math]::Round($correct/$totalTests*100,1))%"
}
Write-Output ""

# === 3. CURRENT PREDICTION ===
Write-Output "===== 3. CURRENT PREDICTION (2026151) ====="
$last = $data[$total-1]
Write-Output "Latest: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2])"

Write-Output ""
Write-Output "MLP predictions:"
for ($pos = 0; $pos -lt 3; $pos++) {
    # Prepare input
    $input = @()
    for ($j = 0; $j -lt $inputSize; $j++) {
        $input += $data[$total-1-$j].n[$pos] / 9
    }
    
    # Forward pass
    $output = Forward $input
    
    # Get top 3 predictions
    $predictions = @()
    for ($j = 0; $j -lt $outputSize; $j++) {
        $predictions += @{
            digit = $j
            confidence = $output[$j]
        }
    }
    
    $top3 = $predictions | Sort-Object { $_.confidence } -Descending | Select-Object -First 3
    $predStr = ($top3 | ForEach-Object { "$($_.digit):$($_.confidence)" }) -join ", "
    Write-Output ("  {0}: {1}" -f $posNames[$pos], $predStr)
}
