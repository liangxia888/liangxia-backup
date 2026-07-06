$token = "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"
$headers = @{
    "Authorization" = "Bearer $token"
    "Accept" = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

Write-Host "=== Create liangxia-backup repo ===" -ForegroundColor Cyan

$body = @{
    name = "liangxia-backup"
    description = "Auto-backup for LiangXia memory, code, and configs"
    private = $false
    auto_init = $true
} | ConvertTo-Json

try {
    $repo = Invoke-RestMethod -Uri "https://api.github.com/user/repos" -Headers $headers -Method Post -Body $body -ContentType "application/json"
    Write-Host "Repo created!" -ForegroundColor Green
    Write-Host "  Full name: $($repo.full_name)"
    Write-Host "  URL: $($repo.html_url)"
    Write-Host "  Clone: $($repo.clone_url)"
    Write-Host "  Default branch: $($repo.default_branch)"
} catch {
    Write-Host "Failed!" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)"
    if ($_.Exception.Response) {
        $reader = [System.IO.StreamReader]::new($_.Exception.Response.GetResponseStream())
        $body = $reader.ReadToEnd()
        Write-Host "Body: $body"
    }
}