# Airbnb Market Explorer

Open the [group dashboard HTML](dashboard/Group_Airbnb_Dashboard.html) in a current browser. On GitHub, download the HTML first and then open the local file. The tabs follow the A to F sequence, with separate map pages next to their owners. Live map basemaps require internet access.

Click **Source Code** in the top-right corner to view the current part's R Markdown. The file selector also lists the group assembly source and the other parts. The code viewer works with the downloaded HTML.

## Source files

| Part | Author | Dashboard R Markdown | Analysis and supporting files |
| --- | --- | --- | --- |
| A | Yucheng Li | [Part_A_Dashboard.Rmd](parts/part-a/Part_A_Dashboard.Rmd) | Tokyo supply and prices |
| B | Li Kexin | [Part_B_Dashboard.Rmd](parts/part-b/Part_B_Dashboard.Rmd) | [Analysis report](parts/part-b/Part_B_Location_and_Amenities.Rmd), [map source](parts/part-b/Question_1_Map.Rmd), [R scripts](parts/part-b/R/), [data](parts/part-b/data/) and [tables](parts/part-b/tables/) |
| C | Wang Linchen | [Tokyo_Ratings_Linked.Rmd](parts/part-c/Linked_Ratings/Tokyo_Ratings_Linked.Rmd) | [Support files](parts/part-c/Linked_Ratings/support/), [reviewed preview](parts/part-c/Tokyo_C2_Map_Six_Ratings_Preview.html) and [earlier analysis](parts/part-c/analysis/WangLinchen_2430034067_Dashboard_EN.Rmd) |
| D | HaoShuai Zhang | [HaoShuaiZhang_2430026265_Dashboard_EN.Rmd](parts/part-d/Source/HaoShuaiZhang_2430026265_Dashboard_EN.Rmd) | Tokyo prices and ratings, with the analysis data embedded in its source |
| E | Yumeng JIN | [Part_E_Dashboard.Rmd](parts/part-e/Part_E_Dashboard.Rmd) | [Part_E.Rmd](parts/part-e/Part_E.Rmd) provides the analysis and chart code |
| F | Yingyao LI | [PartF_Dashboard.Rmd](parts/part-f/PartF_Dashboard.Rmd) | [Original PartF.Rmd](parts/part-f/PartF.Rmd), [repository-ready analysis Rmd](parts/part-f/Global_Airbnb_Host_Strategy.Rmd) and [PartF.html](parts/part-f/PartF.html) |

## Run and rebuild

Keep the repository's directory structure intact. Use R and Pandoc, which is included with RStudio. For the dashboards, install any missing R packages from the list below.

```r
install.packages(c(
  "rmarkdown", "knitr", "base64enc", "flexdashboard", "htmltools", "htmlwidgets",
  "dplyr", "tidyr", "tidyselect", "tibble", "readr", "sf", "ggplot2", "scales",
  "ggiraph", "plotly", "leaflet", "jsonlite", "patchwork", "digest"
))
```

1. To rebuild a part, open its Dashboard Rmd from the table in RStudio and choose **Knit**. Part C's current build uses its bundled preview for existing widgets and recalculates the linked density analysis using the shared cleaned data. The earlier C analysis is included for reference and also needs the original Tokyo small-area shapefile and town-name CSV.
2. From the repository root, run the command below to build the group dashboard. It embeds the six supplied HTML pages and the R Markdown shown in the source viewer. To incorporate a changed chart, first regenerate that part's HTML and then run the group build.

```r
rmarkdown::render("dashboard/Group_Airbnb_Dashboard.Rmd")
```

The [shared data directory](data/) contains the cleaned five-city snapshot and preprocessing scripts. Part B includes its own prepared Tokyo inputs. For F's full strategy report, use the repository-ready Rmd in the table and install `GGally` as well.
