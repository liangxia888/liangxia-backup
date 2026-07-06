# 福彩3D数据源追踪

## 已确认不可用
- cwl.gov.cn (福彩官网) - 云安全防护(haplat.net) 403拦截，IP已被标记
- 500.com - 全站改版，所有老URL返回404
- zhcw.com (中彩网) - 改版，404
- cjcp.cn (彩经网) - JS渲染，curl/抓取不到数据
- api.jisuapi.com - 超时
- api.caipiaokong.com - 无响应
- api.fc3d.com - 超时

## 已确认可用
- sporttery.cn API - 仅体育彩票（排列5等），无福彩3D数据
  - URL: https://webapi.sporttery.cn/gateway/lottery/getHistoryPageListV1.qry
  - gameNo=350133 (排列5)

## 待尝试
- ip138 彩票接口
- GitHub 开源数据仓库
- 百度搜索结果中的数据片段
- 老板手动提供数据

## 备注
福彩3D是福利彩票(cwl.gov.cn)，不是体育彩票(sporttery.cn)
两个系统完全独立，数据不互通
