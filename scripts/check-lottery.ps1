try {
    $response = Invoke-RestMethod 'https://www.cwl.gov.cn/cwl_admin/front/cwlkj/search/kjxx/findDrawNotice?name=3d&issueCount=3&issueStart=&issueEnd=&dayStart=&dayEnd=&pageNo=1&pageSize=3&week=&systemType=PC' -TimeoutSec 10
    foreach ($item in $response.result) {
        Write-Output "Code: $($item.code) Red: $($item.red) Date: $($item.date)"
    }
} catch {
    Write-Output "Error: $($_.Exception.Message)"
}
