$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$json = Get-Content "D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$all = @($json | Sort-Object { [int]$_.period })
$last50 = @($all | Select-Object -Last 50)
$latest = $all[-1]

Write-Output "===== FC3D Analysis Report ====="
Write-Output "Range: $($last50[0].period) - $($last50[-1].period) (50 periods)"
Write-Output "Latest: Period $($latest.period) => $($latest.nums[0]) $($latest.nums[1]) $($latest.nums[2])"

# Frequency
$bf=@();$sf=@();$gf=@()
for($i=0;$i-le 9;$i++){$bf+=0;$sf+=0;$gf+=0}
$sums=@();$spans=@()
foreach($item in $last50){
    $n=$item.nums
    $bf[[int]$n[0]]++;$sf[[int]$n[1]]++;$gf[[int]$n[2]]++
    $s=[int]$n[0]+[int]$n[1]+[int]$n[2]; $sums+=$s
    $mx=[Math]::Max([int]$n[0],[Math]::Max([int]$n[1],[int]$n[2]))
    $mn=[Math]::Min([int]$n[0],[Math]::Min([int]$n[1],[int]$n[2]))
    $spans+=($mx-$mn)
}

Write-Output ""
Write-Output "--- Frequency (50 periods) ---"
$bStr="Bai: "; for($i=0;$i-le 9;$i++){$bStr+="$i`:$($bf[$i]) "}; Write-Output $bStr
$sStr="Shi: "; for($i=0;$i-le 9;$i++){$sStr+="$i`:$($sf[$i]) "}; Write-Output $sStr
$gStr="Ge:  "; for($i=0;$i-le 9;$i++){$gStr+="$i`:$($gf[$i]) "}; Write-Output $gStr

Write-Output ""
Write-Output "--- Odd/Even Ratio ---"
$oe=@{}
foreach($item in $last50){$n=$item.nums;$o=0;foreach($v in $n){if([int]$v%2-eq 1){$o++}};$k="$o`:$((3-$o))";if(-not $oe.ContainsKey($k)){$oe[$k]=0};$oe[$k]++}
foreach($k in ($oe.Keys|Sort-Object)){"  $k => $($oe[$k])x"}

Write-Output ""
Write-Output "--- Big/Small Ratio ---"
$bs=@{}
foreach($item in $last50){$n=$item.nums;$b=0;foreach($v in $n){if([int]$v-ge 5){$b++}};$k="$b`:$((3-$b))";if(-not $bs.ContainsKey($k)){$bs[$k]=0};$bs[$k]++}
foreach($k in ($bs.Keys|Sort-Object)){"  $k => $($bs[$k])x"}

Write-Output ""
Write-Output "--- Sum Value Top10 ---"
$sumF=@{}
foreach($s in $sums){if(-not $sumF.ContainsKey($s)){$sumF[$s]=0};$sumF[$s]++}
$avgSum=[Math]::Round(($sums|Measure-Object -Average).Average,1)
foreach($k in ($sumF.Keys|Sort-Object {$sumF[$_]} -Descending|Select-Object -First 10)){"  Sum $k => $($sumF[$k])x"}
Write-Output "  Avg Sum: $avgSum"

Write-Output ""
Write-Output "--- Span Top5 ---"
$spanF=@{}
foreach($s in $spans){if(-not $spanF.ContainsKey($s)){$spanF[$s]=0};$spanF[$s]++}
foreach($k in ($spanF.Keys|Sort-Object {$spanF[$_]} -Descending|Select-Object -First 5)){"  Span $k => $($spanF[$k])x"}

Write-Output ""
Write-Output "--- Gap Analysis (Bai) ---"
for($d=0;$d-le 9;$d++){
    $gap=-1
    for($i=$all.Count-1;$i-ge 0;$i--){if([int]$all[$i].nums[0]-eq $d){$gap=$all.Count-1-$i;break}}
    "  $d => ${gap} periods ago"
}

Write-Output ""
Write-Output "--- Last 10 Draws ---"
$recent=@($all|Select-Object -Last 10)
foreach($item in $recent){
    "  $($item.period): $($item.nums[0]) $($item.nums[1]) $($item.nums[2])"
}
