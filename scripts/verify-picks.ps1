# FC3D Pick Verifier - Check each pick against patterns
param([string]$PicksFile = "")

# Historical pattern analysis (from recent 50 periods)
$validSumRange = @(7, 22)  # Most common sum range
$validSpanRange = @(2, 8)  # Most common span
$commonOddRatios = @("1:2", "2:1")  # Most common odd:even
$commonBigRatios = @("1:2", "2:1")  # Most common big:small
$typeWeights = @{ "Zu6" = 1.0; "Zu3" = 0.3; "BaoZi" = 0.01 }  # Zu6 most common

Write-Output "=== PICK VERIFICATION SYSTEM ==="
Write-Output ""

# Read picks from script output
$picks = @(
    @{n="694";s=19;sp=5;t="Zu6"},@{n="294";s=15;sp=7;t="Zu6"},@{n="494";s=17;sp=5;t="Zu3"},
    @{n="894";s=21;sp=5;t="Zu6"},@{n="794";s=20;sp=5;t="Zu6"},@{n="696";s=21;sp=3;t="Zu3"},
    @{n="296";s=17;sp=7;t="Zu6"},@{n="690";s=15;sp=9;t="Zu6"},@{n="684";s=18;sp=4;t="Zu6"},
    @{n="496";s=19;sp=5;t="Zu6"},@{n="896";s=23;sp=3;t="Zu6"},@{n="796";s=22;sp=3;t="Zu6"},
    @{n="290";s=11;sp=9;t="Zu6"},@{n="284";s=14;sp=6;t="Zu6"},@{n="490";s=13;sp=9;t="Zu6"},
    @{n="890";s=17;sp=9;t="Zu6"},@{n="790";s=16;sp=9;t="Zu6"},@{n="484";s=16;sp=4;t="Zu3"},
    @{n="884";s=20;sp=4;t="Zu3"},@{n="784";s=19;sp=4;t="Zu6"},@{n="094";s=13;sp=9;t="Zu6"},
    @{n="194";s=14;sp=8;t="Zu6"},@{n="614";s=11;sp=5;t="Zu6"},@{n="686";s=20;sp=2;t="Zu3"},
    @{n="214";s=7;sp=3;t="Zu6"},@{n="697";s=22;sp=3;t="Zu6"},@{n="286";s=16;sp=6;t="Zu6"},
    @{n="680";s=14;sp=8;t="Zu6"},@{n="414";s=9;sp=3;t="Zu3"},@{n="486";s=18;sp=4;t="Zu6"}
)

$verified = @()
$rejected = @()

foreach ($p in $picks) {
    $score = 0
    $reasons = @()
    
    # Check sum range
    if ($p.s -ge $validSumRange[0] -and $p.s -le $validSumRange[1]) { $score += 2; $reasons += "sumOK" }
    else { $score -= 3; $reasons += "sumBad" }
    
    # Check span
    if ($p.sp -ge $validSpanRange[0] -and $p.sp -le $validSpanRange[1]) { $score += 1; $reasons += "spanOK" }
    else { $score -= 1; $reasons += "spanBad" }
    
    # Check type (Zu6 preferred)
    $score += $typeWeights[$p.t] * 2
    $reasons += "type=$($p.t)"
    
    # Check odd:even
    $digits = @([int]$p.n[0]-48, [int]$p.n[1]-48, [int]$p.n[2]-48)
    $odd = ($digits | Where-Object { $_ % 2 -eq 1 }).Count
    $even = 3 - $odd
    $ratio = "${odd}:${even}"
    if ($commonOddRatios -contains $ratio) { $score += 1; $reasons += "oddOK" }
    
    # Check big:small
    $big = ($digits | Where-Object { $_ -ge 5 }).Count
    $small = 3 - $big
    $bratio = "${big}:${small}"
    if ($commonBigRatios -contains $bratio) { $score += 1; $reasons += "bigOK" }
    
    $p | Add-Member -NotePropertyName "score" -NotePropertyValue $score -Force
    $p | Add-Member -NotePropertyName "reasons" -NotePropertyValue ($reasons -join ",") -Force
    
    if ($score -ge 3) { $verified += $p } else { $rejected += $p }
}

Write-Output "Verified picks (score >= 3): $($verified.Count)"
Write-Output "Rejected picks: $($rejected.Count)"
Write-Output ""
Write-Output "Top 20 verified:"
$n = 1
foreach ($p in $verified | Sort-Object { $_.score } -Descending | Select-Object -First 20) {
    Write-Output "  $n. $($p.n) (sum=$($p.s) span=$($p.sp) $($p.t) score=$($p.score))"
    $n++
}
