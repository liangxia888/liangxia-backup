$token = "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"
$headers = @{
    "Authorization" = "Bearer $token"
    "Accept" = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

Write-Host "=== Verify liangxia-backup ===" -ForegroundColor Cyan
try {
    $repo = Invoke-RestMethod -Uri "https://api.github.com/repos/liangxia888/liangxia-backup" -Headers $headers -Method Get
    Write-Host "Repo: $($repo.full_name)" -ForegroundColor Green
    Write-Host "  Private: $($repo.private)"
    Write-Host "  Description: $($repo.description)"
    Write-Host "  Default branch: $($repo.default_branch)"
    Write-Host "  Stars: $($repo.stargazers_count)"
    Write-Host "  Clone URL: $($repo.clone_url)"
    
    Write-Host "`n=== Scopes ===" -ForegroundColor Cyan
    $resp = Invoke-WebRequest -Uri "https://api.github.com/user" -Headers $headers -Method Get
    $scopes = $resp.Headers["X-OAuth-Scopes"]
    if ($scopes) { Write-Host "OAuth Scopes: $scopes" }
    
    Write-Host "`n=== Try write README test ===" -ForegroundColor Cyan
    $body = @{
        message = "Test write from LiangXia"
        content = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes("# Test`n凉夏 writes here"))
    } | ConvertTo-Json
    try {
        $write = Invoke-RestMethod -Uri "https://api.github.com/repos/liangxia888/liangxia-backup/contents/TEST.md" -Headers $headers -Method Put -Body $body -ContentType "application/json"
        Write-Host "Write SUCCESS! Commit: $($write.commit.sha)" -ForegroundColor Green
        Write-Host "  URL: $($write.content.html_url)"
    } catch {
        $code = $_.Exception.Response.StatusCode.value__
        Write-Host "Write FAILED (HTTP $code): $($_.Exception.Message)" -ForegroundColor Red
    }
} catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
}