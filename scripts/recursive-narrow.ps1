# 递推窄距模式检测
# 老板说的规律：当百位出5后，下期百位递减（4→3→2）
# 通用化：当数字X出现在位置P，第N次出现时，下期距离 = f(N)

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

$posNames = @("bai","shi","ge")

Write-Output "=== 递推窄距模式检测 ==="
Write-Output ""

# For each position, for each digit, collect occurrence sequence
# When digit X appears for the Nth time at position P, what's the distance to next?
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "===== $pn ====="
    
    for ($target = 0; $target -le 9; $target++) {
        # Find all occurrences of target at this position
        $occurrences = @()
        for ($i = 0; $i -lt $total - 1; $i++) {
            if ($data[$i].n[$pos] -eq $target) {
                $next_ = $data[$i+1].n[$pos]
                $dist = $next_ - $target
                $occurrences += @{
                    idx = $i
                    period = $data[$i].period
                    nextP = $data[$i+1].period
                    next_ = $next_
                    dist = $dist
                }
            }
        }
        
        if ($occurrences.Count -lt 3) { continue }
        
        # Check if distances follow arithmetic progression
        $dists = $occurrences | ForEach-Object { $_.dist }
        
        # Check for decreasing pattern (like 5→4→3→2)
        $isDecreasing = $true
        for ($i = 1; $i -lt $dists.Count; $i++) {
            if ($dists[$i] -ge $dists[$i-1]) { $isDecreasing = $false; break }
        }
        
        # Check for increasing pattern
        $isIncreasing = $true
        for ($i = 1; $i -lt $dists.Count; $i++) {
            if ($dists[$i] -le $dists[$i-1]) { $isIncreasing = $false; break }
        }
        
        # Check for arithmetic progression
        $isAP = $false
        $delta = 0
        if ($dists.Count -ge 3) {
            $delta = $dists[1] - $dists[0]
            $isAP = $true
            for ($i = 2; $i -lt $dists.Count; $i++) {
                if ($dists[$i] - $dists[$i-1] -ne $delta) { $isAP = $false; break }
            }
        }
        
        if ($isDecreasing -or $isIncreasing -or $isAP) {
            $patternType = if ($isDecreasing) { "DECREASING" } elseif ($isIncreasing) { "INCREASING" } else { "AP(delta=$delta)" }
            $seqStr = ($occurrences | ForEach-Object { "$target->$($_.next_)" }) -join ", "
            $distStr = $dists -join ","
            
            # Predict next
            $nextDist = if ($isAP) { $dists[$dists.Count-1] + $delta } else { $dists[$dists.Count-1] - 1 }
            $predNum = $target + $nextDist
            
            Write-Output "  $pn=$target ($($occurrences.Count)x): $patternType"
            Write-Output "    seq: $seqStr"
            Write-Output "    dist: $distStr"
            if ($predNum -ge 0 -and $predNum -le 9) {
                Write-Output "    PREDICT: $predNum"
            }
            Write-Output ""
        }
    }
}

# === Backtest this specific pattern ===
Write-Output "=== BACKTESTING: 递推窄距 ==="
Write-Output ""

$correct = 0
$totalTests = 0

for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    
    for ($target = 0; $target -le 9; $target++) {
        # Find all occurrences
        $occurrences = @()
        for ($i = 0; $i -lt $total; $i++) {
            if ($data[$i].n[$pos] -eq $target) {
                $occurrences += $i
            }
        }
        
        if ($occurrences.Count -lt 4) { continue }
        
        # For each occurrence after the 3rd, check if the pattern holds
        for ($j = 2; $j -lt $occurrences.Count; $j++) {
            $idx = $occurrences[$j]
            if ($idx -ge $total - 1) { continue }
            
            # Get distances for first j+1 occurrences
            $dists = @()
            for ($k = 0; $k -le $j; $k++) {
                $occIdx = $occurrences[$k]
                if ($occIdx -lt $total - 1) {
                    $dists += ($data[$occIdx+1].n[$pos] - $target)
                }
            }
            
            if ($dists.Count -lt 3) { continue }
            
            # Check if it's an AP
            $delta = $dists[1] - $dists[0]
            $isAP = $true
            for ($k = 2; $k -lt $dists.Count; $k++) {
                if ($dists[$k] - $dists[$k-1] -ne $delta) { $isAP = $false; break }
            }
            
            if ($isAP -and $delta -ne 0) {
                $totalTests++
                $nextDist = $dists[$dists.Count-1] + $delta
                $predNum = $target + $nextDist
                $actualNum = $data[$idx+1].n[$pos]
                
                if ($predNum -ge 0 -and $predNum -le 9) {
                    if ($predNum -eq $actualNum) {
                        $correct++
                        Write-Output "  HIT: $pn=$target at $($data[$idx].period) predicted=$predNum actual=$actualNum"
                    }
                }
            }
        }
    }
}

Write-Output ""
Write-Output "Results: $correct / $totalTests = $([math]::Round($correct/[math]::Max(1,$totalTests)*100,1))%"
