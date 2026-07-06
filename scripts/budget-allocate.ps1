# FC3D Budget-Optimized Allocator
param([decimal]$Budget = 50, [string]$Mode = "jiao")  # jiao=角, yuan=元

$ErrorActionPreference = "SilentlyContinue"

Write-Output "=== FC3D BUDGET ALLOCATOR ==="
Write-Output "Budget: $($Budget)元 | Mode: $Mode"
Write-Output ""

# Platform rates (higher than lottery station)
$zhixuanReturn = if ($Mode -eq "jiao") { 98 } else { 1960 }  # 角=98, 元=1960
$zhixuanCost = if ($Mode -eq "jiao") { 0.2 } else { 2 }  # 角=0.2元/注, 元=2元/注
$zu6_7codeCost = if ($Mode -eq "jiao") { 3.5 } else { 35 }
$zu6_7codeReturn = if ($Mode -eq "jiao") { 16.3 } else { 163 }  # 平台1元=163, 角=16.3
$zu6_6codeCost = if ($Mode -eq "jiao") { 2 } else { 20 }
$zu6_6codeReturn = if ($Mode -eq "jiao") { 16.3 } else { 163 }
$zu3_4codeCost = if ($Mode -eq "jiao") { 1.2 } else { 12 }  # 组三复式4码
$zu3_4codeReturn = if ($Mode -eq "jiao") { 17.3 } else { 173 }  # 组三奖金346/2=173

Write-Output "Platform rates ($Mode mode):"
Write-Output "  直选: cost=$($zhixuanCost)元/注 return=$($zhixuanReturn)元"
Write-Output "  组六7码: cost=$($zu6_7codeCost)元 return=$($zu6_7codeReturn)元"
Write-Output "  组三4码: cost=$($zu3_4codeCost)元 return=$($zu3_4codeReturn)元"
Write-Output ""

# Strategy allocation
# 100注直选 at 角 = 20元
# 组六7码 x3 = 10.5元
# 组三4码 x3 = 3.6元
# Total: 34.1元 (留15.9元给倍投)

$zhixuanCount = 100
$zhixuanTotal = $zhixuanCount * $zhixuanCost
$zu6Count = 3
$zu6Total = $zu6Count * $zu6_7codeCost
$zu3Count = 3
$zu3Total = $zu3Count * $zu3_4codeCost
$totalCost = $zhixuanTotal + $zu6Total + $zu3Total
$remaining = $Budget - $totalCost

Write-Output "=== ALLOCATION ==="
Write-Output "  100注直选 ($Mode): $($zhixuanTotal)元"
Write-Output "  3组组六7码 ($Mode): $($zu6Total)元"
Write-Output "  3组组三4码 ($Mode): $($zu3Total)元"
Write-Output "  总计: $($totalCost)元"
Write-Output "  剩余(可用于倍投): $($remaining)元"
Write-Output ""

# Profit analysis
$hitZhixuan = 1  # If 1 straight hits
$profitZhixuan = $zhixuanReturn - $totalCost
$hitZu6 = 1
$profitZu6 = $zu6_7codeReturn - $totalCost
$hitZu3 = 1
$profitZu3 = $zu3_4codeReturn - $totalCost

Write-Output "=== PROFIT ANALYSIS ==="
Write-Output "  中1注直选: +$($profitZhixuan)元"
Write-Output "  中1组组六: +$($profitZu6)元"
Write-Output "  中1组组三: +$($profitZu3)元"
Write-Output "  中1直选+1组六: +$($zhixuanReturn + $zu6_7codeReturn - $totalCost)元"
Write-Output ""

# Coverage analysis
Write-Output "=== COVERAGE ==="
Write-Output "  直选100注: 覆盖100/1000 = 10%"
Write-Output "  组六7码x3: 覆盖3*C(7,3)=105种组六 (共120种组六) = 87.5%"
Write-Output "  组三4码x3: 覆盖3*C(4,2)=18种组三 (共90种组三) = 20%"
Write-Output "  综合: 直选10% + 组六87.5% + 组三20%"
Write-Output ""
Write-Output "NOTE: 组六7码不中组三! 必须买组三覆盖!"
