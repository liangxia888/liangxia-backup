$token = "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"
$headers = @{
    "Authorization" = "Bearer $token"
    "Accept" = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
}

Write-Host "=== Check OAuth Scopes ===" -ForegroundColor Cyan

$response = Invoke-WebRequest -Uri "https://api.github.com/user" -Headers $headers -Method Get
Write-Host "Status: $($response.StatusCode)"
foreach ($key in @("X-OAuth-Scopes","X-Accepted-OAuth-Scopes")) {
    $val = $response.Headers[$key]
    if ($val) { Write-Host "  $key = $val" }
}

Write-Host "`n=== List Repos ===" -ForegroundColor Cyan
$repos = Invoke-RestMethod -Uri "https://api.github.com/user/repos?per_page=10" -Headers $headers -Method Get
Write-Host "Found $($repos.Count) repos"
foreach ($r in $repos) {
    Write-Host "  - $($r.full_name) (private: $($r.private))"
}

Write-Host "`n=== Check liangxia-backup repo ===" -ForegroundColor Cyan
try {
    $exists = Invoke-RestMethod -Uri "https://api.github.com/repos/liangxia888/liangxia-backup" -Headers $headers -Method Get
    Write-Host "Repo exists: $($exists.full_name)"
    Write-Host "  Private: $($exists.private)"
    Write-Host "  Default branch: $($exists.default_branch)"
} catch {
    $code = $_.Exception.Response.StatusCode.value__
    Write-Host "Repo not found (HTTP $code)"
}