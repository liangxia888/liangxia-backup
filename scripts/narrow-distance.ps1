# 窄距规律系统分析
$ErrorActionPreference = "SilentlyContinue"
$allLines = @()
Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-early.csv" -Encoding UTF8 | ForEach-Object { $allLines += $_ }
Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d_sina_history.csv" -Encoding UTF8 | ForEach-Object { $allLines += $_ }

$data = @()
$seen = @{}
foreach ($line in $allLines) {
    if ($line -match '^(\d{7}),(\d),(\d),(\d)$') {
        $p = $matches[1]
        if (-not $seen.ContainsKey($p)) {
            $seen[$p] = $true
            $data += @{ period = $p; n = @([int]$matches[2],[int]$matches[3],[int]$matches[4]) }
        }
    }
}
$data = $data | Sort-Object { $_.period }
$posNames = @("bai","shi","ge")

Write-Output "=== DATA: $($data.Count) periods ==="
Write-Output ""

# For each position, for each digit, collect distance sequences
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    Write-Output "===== $pn ====="
    
    for ($target = 0; $target -le 9; $target++) {
        $distSeq = @()
        for ($i = 0; $i -lt $data.Count - 1; $i++) {
            if ($data[$i].n[$pos] -eq $target) {
                $next_ = $data[$i+1].n[$pos]
                $distSeq += ($next_ - $target)
            }
        }
        if ($distSeq.Count -lt 3) { continue }
        
        # Check arithmetic progression in last N distances
        for ($len = 3; $len -le [math]::Min(6, $distSeq.Count); $len++) {
            $start = $distSeq.Count - $len
            $dists = $distSeq[$start..($distSeq.Count-1)]
            
            $delta = $dists[1] - $dists[0]
            $isAP = $true
            for ($k = 2; $k -lt $dists.Count; $k++) {
                if ($dists[$k] - $dists[$k-1] -ne $delta) { $isAP = $false; break }
            }
            if ($isAP -and $delta -ne 0) {
                $nextDist = $dists[$dists.Count-1] + $delta
                $nextNum = $target + $nextDist
                if ($nextNum -ge 0 -and $nextNum -le 9) {
                    $distStr = $dists -join ","
                    Write-Output "  $pn=$target dist=[$distStr] delta=$delta => next_dist=$nextDist => predict=$nextNum"
                }
            }
        }
        
        # Check cycle patterns
        if ($distSeq.Count -ge 4) {
            $recent = $distSeq[($distSeq.Count-4)..($distSeq.Count-1)]
            for ($cycle = 2; $cycle -le 2; $cycle++) {
                $match = $true
                for ($k = $cycle; $k -lt $recent.Count; $k++) {
                    if ($recent[$k] -ne $recent[$k % $cycle]) { $match = $false; break }
                }
                if ($match) {
                    $nextDist = $recent[$recent.Count % $cycle]
                    $nextNum = $target + $nextDist
                    if ($nextNum -ge 0 -and $nextNum -le 9) {
                        $cycStr = ($recent[0..($cycle-1)]) -join ","
                        Write-Output "  $pn=$target cycle=[$cycStr] => next_dist=$nextDist => predict=$nextNum"
                    }
                }
            }
        }
    }
    Write-Output ""
}

# Last period
$last = $data[$data.Count-1]
Write-Output "=== LAST: $($last.period) = $($last.n[0]) $($last.n[1]) $($last.n[2]) ==="
Write-Output ""

# For current digit, show full history and predictions
for ($pos = 0; $pos -lt 3; $pos++) {
    $pn = $posNames[$pos]
    $current = $last.n[$pos]
    Write-Output "$pn current=$current"
    
    $distSeq = @()
    $periods = @()
    for ($i = 0; $i -lt $data.Count - 1; $i++) {
        if ($data[$i].n[$pos] -eq $current) {
            $next_ = $data[$i+1].n[$pos]
            $distSeq += ($next_ - $current)
            $periods += "$($data[$i].period):$current->$next_"
        }
    }
    
    if ($distSeq.Count -gt 0) {
        Write-Output "  history: $($periods -join ', ')"
        Write-Output "  dist_seq: $($distSeq -join ', ')"
        
        # Frequency of distances
        $df = @{}
        foreach ($d in $distSeq) { 
            if (-not $df.ContainsKey($d)) { $df[$d] = 0 }
            $df[$d]++ 
        }
        $topD = $df.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5
        Write-Output "  top_dist: $(($topD | ForEach-Object { "d$($_.Key)x$($_.Value)" }) -join ', ')"
        
        # Predictions based on recent pattern
        $last3 = $distSeq[($distSeq.Count-3)..($distSeq.Count-1)]
        Write-Output "  last3_dist: $($last3 -join ', ')"
    }
    Write-Output ""
}
