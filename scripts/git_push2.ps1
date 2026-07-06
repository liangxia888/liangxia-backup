Set-Location D:\OpenClaw\data\.openclaw\workspace

$token = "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"

# Use token in URL
git remote set-url origin "https://liangxia888:$token@github.com/liangxia888/liangxia-backup.git"
Write-Host "Remote URL set with token" -ForegroundColor Cyan

git remote -v
Write-Host "`n=== git push ===" -ForegroundColor Cyan
git push -u origin main --force 2>&1 | Tee-Object -Variable pushOutput

Write-Host "`n=== Done ===" -ForegroundColor Green
Write-Host $pushOutput