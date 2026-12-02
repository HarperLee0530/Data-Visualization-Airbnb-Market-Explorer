# 东京、伦敦、纽约、开普敦、悉尼 Airbnb 房源数据

从 `clean/listings.csv.gz` 开始做分析。一行是一座城市在本次快照中的一套挂牌房源，主键是 `city + id`。主表保留没有标价或尚无评分的记录，便于先计算覆盖率，再按具体问题选择样本。

## 文件入口

| 文件 | 用途 |
|---|---|
| `clean/listings.csv.gz` | 五城合并分析表。含本币和日元标价、房型容量、街区、经纬度、入住晚数、设施、总评分和各评分细项 |
| `clean/city_summary.csv` | 每城的原始数、清洗后数量、价格与评分缺失、可比双人整套数量、三晚住宿条件及地图匹配情况，可直接放入预处理汇报 |
| `clean/neighbourhoods.geojson` | 五城的街区边界。先把房源按 `area_id` 汇总成每个街区一行，再用同名字段连接地图 |
| `raw/<城市>/` | 每城的 `listings.csv.gz` 和 `neighbourhoods.geojson` 原件。原始房源表含全部 90 个来源字段，清洗表只保留本项目使用的字段 |
| `sources.csv`、`fx_rates.csv` | 每个原始文件的来源、快照日期、字节数和 SHA-256，以及同一基准日的汇率和来源 |
| `preprocess.R`、`prepare_boundaries.R` | 可重跑的 R 脚本。前者会调用后者，并生成 `clean/` 下的三个文件 |

## 在 R 中读取

把 R 的工作目录设为本 README 所在的文件夹。读取字符串形式的 ID 可以保留所有位数，双击 CSV 后再用 Excel 另存可能改变较长的 ID。

```r
library(readr)
library(dplyr)

x <- read_csv(
  "clean/listings.csv.gz",
  col_types = cols(id = col_character(), host_id = col_character()),
  num_threads = 1, show_col_types = FALSE
)

# 第 9 题：先保留无评分记录，再计算每城有标价双人整套的缺失率。
x |>
  filter(is_entire_for_two, price_status == "positive") |>
  summarise(n = n(), missing_rating = mean(rating_status == "missing"),
            invalid_rating = mean(rating_status == "invalid"), .by = city)

# 第 4 题：东京、双人整套、至少 5 条评论、原始总评分恰为 4.90。
tokyo_490 <- x |>
  filter(city == "tokyo", is_entire_for_two, eligible_rating, rating_exact_490)
quantile(tokyo_490$price_local, c(0.1, 0.5, 0.9))
```

## 字段和分母

| 字段 | 含义 |
|---|---|
| `snapshot_date`、`last_scraped` | 前者是 Inside Airbnb 发布目录中的城市快照日期，后者是具体房源实际抓取日期，两者可以不同 |
| `price_local`、`currency`、`price_status` | 正的每晚挂牌价按城市本币记录。原始导出即使显示美元符号，也按城市货币解释。缺价、无法解析及非正价格保留记录，数值留空，状态分别为 missing、invalid、nonpositive |
| `price_jpy` | 本币标价乘以 2026-09-25 每一单位本币折合的日元数，四舍五入至两位小数。比较共同旅行预算可用此列，城内价格分位数用 `price_local`。[欧洲央行参考汇率](https://data-api.ecb.europa.eu/service/data/EXR/D.USD+GBP+AUD+ZAR+JPY.EUR.SP00.A?startPeriod=2026-09-25&endPeriod=2026-09-25&format=csvdata) |
| `is_entire_for_two` | 房型为 Entire home/apt，最多容纳人数恰为 2。单独用这个字段不会排除缺价或无评分房源 |
| `eligible_rating` | 正标价、总评分在 1–5 分内且评论数至少为 5。分析某个评分细项时，还须检查该细项是否有值 |
| `rating_status` | 区分 valid、来源留空 missing、超出 1–5 范围的 invalid。后两种记录的清洗后总评分都留空，计算来源无评分比例请单独使用 missing |
| `rating_exact_490`、`high_rating_490` | 分别表示原始总评恰为 4.90、至少为 4.90。有总评分才赋值。开场同分比较用前者，计算高分率用后者 |
| `amenities`、`amenities_status` | 保留原始 JSON 清单，状态为 listed、empty、missing 或 invalid。已列出其他设施但未提到某项时，该项标记为 FALSE；整份清单空白、空数组或无法解析时，该项保留未知 |
| `has_kitchen`、`has_kitchenette`、`has_washer` | 区分标准厨房和小厨房；洗衣机标记识别 Washer、Free/Paid washer 等写法。比较“列有”和“未列”时应另报整份清单未知数 |
| `within_3_night_limits` | 挂牌的最少入住晚数 ≤ 3 ≤ 最多入住晚数；任一限制缺失或冲突时记为未知。第 17 题以有正标价的双人整套为分母，计算满足晚数和预算的比例。这个指标只衡量挂牌条件，特定日期的可订情况需要日历。纽约普通住宅整套短租还受当地限制。[纽约市说明](https://www.nyc.gov/site/specialenforcement/hosting-STRs/what-is-local-law-18.page) |
| `area_id` | 街区边界的稳定连接键。纽约有三个街区的原始边界各分为两块，已分别合并为一个多面几何，保留原始坐标 |

以城市和字符串 ID 检查重复。完全相同的分析记录可合并，若同一 ID 出现冲突，脚本会提示检查原件。本次不按价格高低删房、不填补缺价或评分。标价描述抓取时的挂牌，评分汇总自历史评论。[Inside Airbnb 数据与署名（CC BY 4.0）](https://insideairbnb.com/get-the-data/) · [来源解释](https://insideairbnb.com/data-assumptions/)

## 这批数据里影响选样的两个发现

- **挂牌价缺失程度因城市而异。** 伦敦的 91,954 条记录中有 32,049 条缺价；东京的 35,970 条记录中有 2,389 条缺价。展示跨城价格和预算比较时，同时标出每城有正标价的房源数。
- **东京的三晚问题有一批房源无法判断。** 东京 6,287 套有正标价的双人整套中，2,386 套的挂牌晚数限制允许住三晚，另有 2,932 套同时缺少最短和最长入住晚数。画第 17 题时把“满足”“不满足”“未知”三组分开显示；只在限制已知记录中计算的比例应单列分母。

## 复现预处理

在本文件夹运行 `Rscript --vanilla preprocess.R`，或把 RStudio 工作目录设到这里后运行 `source("preprocess.R", encoding = "UTF-8")`。使用的 R 包为 readr、dplyr、jsonlite、stringi 和 digest。脚本先核对下载原件的 SHA-256，再重建房源表、地图和核查汇总。本地重跑只读取随附原件和汇率表。

The repository includes the cleaned snapshot used by the dashboards. The preprocessing scripts use the original Inside Airbnb inputs under `raw/` when regenerating the snapshot.
