# FC3D Daily Auto-Fetch Plan
# 每天21:30自动执行（福彩3D每天21:15开奖）

## 步骤
# 1. curl抓取新浪趋势页
# 2. 正则提取50期数据
# 3. 与本地数据合并去重
# 4. 运行分析
# 5. 推送结果给老板

## 数据源
# 主: https://lotto.sina.cn/trend/qxc_qlc_proxy.d.html?lottoType=3d&actionType=chzs
# 备: https://www.cjcp.cn/kaijiang/3d/index.php?qh=XXXXXXX

## 关键信息
# 福彩3D每天21:15开奖
# 新浪数据50期/页
# 需要积累到150期后做更深度分析
