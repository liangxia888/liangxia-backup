Set-Location D:\OpenClaw\data\.openclaw\workspace

$token = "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"

# Set credential helper that returns token
$credScript = @"
echo username=liangxia888
echo password=$token
"@
$credPath = "$env:TEMP\git-cred-helper.sh"
$credScript | Out-File -FilePath $credPath -Encoding ascii

git config --global credential.helper "!bash $credPath"
git config --global credential.UseHttpPath true

Write-Host "Pushing to origin main..." -ForegroundColor Cyan
git push -u origin main --force 2>&1

# Cleanup
Remove-Item $credPath -ErrorAction SilentlyContinue
git config --global --unset credential.helper