$token = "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"
$headers = @{
    "Authorization" = "Bearer $token"
    "Accept" = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

Write-Host "=== GitHub Token验证 ===" -ForegroundColor Cyan

try {
    $user = Invoke-RestMethod -Uri "https://api.github.com/user" -Headers $headers -Method Get
    Write-Host "✅ Token有效!" -ForegroundColor Green
    Write-Host "Login: $($user.login)"
    Write-Host "ID: $($user.id)"
    Write-Host "Name: $($user.name)"
    Write-Host "Public repos: $($user.public_repos)"
    Write-Host "Private repos: $($user.total_private_repos)"
    
    # 测试contents权限
    Write-Host "`n=== 测试Contents权限 ===" -ForegroundColor Cyan
    try {
        $testRepo = Invoke-RestMethod -Uri "https://api.github.com/user/repos?per_page=1" -Headers $headers -Method Get
        if ($testRepo.Count -gt 0) {
            $repo = $testRepo[0]
            Write-Host "测试仓库: $($repo.full_name)"
            # 尝试读文件
            $testFile = Invoke-RestMethod -Uri "https://api.github.com/repos/$($repo.full_name)/contents/README.md" -Headers $headers -Method Get
            Write-Host "✅ Contents Read权限OK: $($testFile.name)"
        }
    } catch {
        Write-Host "Contents权限详情: $($_.Exception.Message)"
    }
    
    # 测试workflows权限（尝试创建一个临时workflow）
    Write-Host "`n=== 测试Workflows权限 ===" -ForegroundColor Cyan
    try {
        if ($testRepo.Count -gt 0) {
            $repo = $testRepo[0]
            # 尝试列workflows
            $workflows = Invoke-RestMethod -Uri "https://api.github.com/repos/$($repo.full_name)/actions/workflows" -Headers $headers -Method Get
            Write-Host "✅ Workflows Read权限OK: $($workflows.total_count) 个workflow"
        }
    } catch {
        Write-Host "Workflows权限: $($_.Exception.Message)"
    }
    
} catch {
    Write-Host "❌ Token验证失败!" -ForegroundColor Red
    Write-Host "错误: $($_.Exception.Message)"
    if ($_.Exception.Response) {
        $reader = [System.IO.StreamReader]::new($_.Exception.Response.GetResponseStream())
        $body = $reader.ReadToEnd()
        Write-Host "详情: $body"
    }
}