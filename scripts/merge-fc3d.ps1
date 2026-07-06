$existingPath = 'D:\OpenClaw\data\.openclaw\workspace\data\fc3d-full.json'
$json = Get-Content $existingPath -Raw -Encoding UTF8 | ConvertFrom-Json
$existingPeriods = @{}
foreach ($item in $json) {
    $existingPeriods[$item.period] = $true
}

# New data from Sina (2026103-2026152)
$newData = @(
    @{period='2026103'; nums=@(6,6,1)},
    @{period='2026104'; nums=@(4,8,2)},
    @{period='2026105'; nums=@(6,3,1)},
    @{period='2026106'; nums=@(9,2,8)},
    @{period='2026107'; nums=@(2,7,8)},
    @{period='2026108'; nums=@(6,7,1)},
    @{period='2026109'; nums=@(1,9,5)},
    @{period='2026110'; nums=@(3,7,9)},
    @{period='2026111'; nums=@(8,6,3)},
    @{period='2026112'; nums=@(0,6,5)},
    @{period='2026113'; nums=@(0,4,0)},
    @{period='2026114'; nums=@(8,6,4)},
    @{period='2026115'; nums=@(5,8,1)},
    @{period='2026116'; nums=@(0,2,0)},
    @{period='2026117'; nums=@(4,1,1)},
    @{period='2026118'; nums=@(1,3,2)},
    @{period='2026119'; nums=@(1,1,2)},
    @{period='2026120'; nums=@(7,3,4)},
    @{period='2026121'; nums=@(3,9,3)},
    @{period='2026122'; nums=@(3,4,6)},
    @{period='2026123'; nums=@(2,0,0)},
    @{period='2026124'; nums=@(2,8,0)},
    @{period='2026125'; nums=@(9,5,4)},
    @{period='2026126'; nums=@(8,4,6)},
    @{period='2026127'; nums=@(7,0,0)},
    @{period='2026128'; nums=@(7,7,6)},
    @{period='2026129'; nums=@(0,2,3)},
    @{period='2026130'; nums=@(2,6,7)},
    @{period='2026131'; nums=@(5,9,8)},
    @{period='2026132'; nums=@(7,5,6)},
    @{period='2026133'; nums=@(0,8,0)},
    @{period='2026134'; nums=@(6,5,4)},
    @{period='2026135'; nums=@(4,8,7)},
    @{period='2026136'; nums=@(8,8,9)},
    @{period='2026137'; nums=@(1,6,5)},
    @{period='2026138'; nums=@(7,9,0)},
    @{period='2026139'; nums=@(2,8,6)},
    @{period='2026140'; nums=@(2,8,5)},
    @{period='2026141'; nums=@(3,9,7)},
    @{period='2026142'; nums=@(8,9,4)},
    @{period='2026143'; nums=@(3,7,6)},
    @{period='2026144'; nums=@(7,2,6)},
    @{period='2026145'; nums=@(2,7,9)},
    @{period='2026146'; nums=@(4,6,4)},
    @{period='2026147'; nums=@(7,1,2)},
    @{period='2026148'; nums=@(4,0,8)},
    @{period='2026149'; nums=@(6,9,6)},
    @{period='2026150'; nums=@(7,2,0)},
    @{period='2026151'; nums=@(6,3,1)},
    @{period='2026152'; nums=@(2,2,0)}
)

$added = 0
foreach ($item in $newData) {
    if (-not $existingPeriods.ContainsKey($item.period)) {
        $json += [PSCustomObject]$item
        $added++
    }
}

# Sort by period
$json = $json | Sort-Object { [int]$_.period }

# Save
$json | ConvertTo-Json -Depth 5 | Set-Content $existingPath -Encoding UTF8

Write-Output "Added $added new periods. Total: $($json.Count)"
Write-Output "Range: $($json[0].period) - $($json[-1].period)"
