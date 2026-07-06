# 福彩3D数据抓取脚本

## 主数据源（已验证可用）
**新浪彩票** - 一次获取50期数据
```
https://lotto.sina.cn/trend/qxc_qlc_proxy.d.html?lottoType=3d&actionType=chzs
```
- 解析方式: 正则匹配 `<td>(2026xxx)</td>` 和 `chartball0[12]">(\d)</td>`
- 数据量: 50期
- 稳定性: 高（新浪CDN）

## 备用数据源
**彩经网** - 逐期获取
```
https://www.cjcp.cn/kaijiang/3d/index.php?qh=2026150
```
- 解析方式: 正则匹配 `qiu_red.>(\d)</span>`
- 数据量: 单期
- 稳定性: 中等

## 不可用的数据源
- cwl.gov.cn - 云安全防护403
- 500.com - 全部404
- zhcw.com - 404
- sporttery.cn - 只有体彩，没有福彩

## 数据存储
- data/fc3d-50.json - 最新50期数据
- data/fc3d_sina_history.csv - 新浪CSV格式

## 每日任务
1. 抓取新浪数据页面
2. 提取最新开奖号码
3. 更新 fc3d-50.json
4. 运行分析
5. 推送结果给老板
