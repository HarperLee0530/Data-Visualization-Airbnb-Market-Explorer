# Airbnb Market Explorer

**DS4073 · Data Visualization Group Project**

This project examines how Airbnb supply, nightly asking prices and guest ratings vary across five cities. Parts A–D study Tokyo, from the types of accommodation available and the amenities they offer to the ratings guests give comparable listings. Part E compares prices in Tokyo and London. Part F draws on all five markets to explore pricing and amenity choices from a host’s perspective.

## Open the dashboard

Extract the course submission ZIP and open the [group dashboard](dashboard/Group_Airbnb_Dashboard.html) in a modern web browser. Choose a member’s name to see their charts. The **Source Code** button in the upper right opens the source for the selected part. Maps that use online basemap tiles need an internet connection to display those tiles. Part D’s Tokyo ward map works offline.

## Team members and analyses

Each row identifies the member responsible for a dashboard and the question their charts address. The source links open files in the extracted project.

| Part | Member and student ID | Research focus | Dashboard source and supporting files |
| --- | --- | --- | --- |
| A | Yucheng Li · 2430034038 | Tokyo’s supply, nightly prices and cost per guest | [Part_A_Dashboard.Rmd][a] |
| B | Li Kexin · 2430025021 | Tokyo neighbourhoods, amenities and price differences | [Part_B_Dashboard.Rmd][b] · [Analysis][b-analysis] · [Map][b-map] · [Scripts][b-scripts] · [Tokyo inputs][b-data] · [Results tables][b-tables] |
| C | Wang Linchen · 2430034067 | Guest rating dimensions and neighbourhood patterns in Tokyo | [Linked_Ratings/Tokyo_Ratings_Linked.Rmd][c] · [Analysis][c-analysis] · [Linked chart code][c-support] · [Preview used by the build][c-preview] |
| D | HaoShuai Zhang · 2430026265 | Tokyo prices and ratings within comparable groups of listings | [Source/HaoShuaiZhang_2430026265_Dashboard_EN.Rmd][d] |
| E | Yumeng JIN · 2430034033 | Capacity, location and amenities in Tokyo and London | [Part_E_Dashboard.Rmd][e] · [Analysis and charts][e-analysis] |
| F | Yingyao LI · 2430024140 | Pricing, amenities and guest satisfaction across five markets | [Dashboard source][f] · [Full analysis to run][f-analysis] · [Rendered report][f-report] |

## Data overview and loading

We used Inside Airbnb’s September 2026 snapshots for Tokyo, London, New York City, Cape Town and Sydney. For each city we downloaded **`listings.csv.gz`** (detailed listing records) and **`neighbourhoods.geojson`** (neighbourhood boundaries). The project combines the five listing files into **`data/clean/listings.csv.gz`**. Each row represents one listing in one city’s snapshot, identified by `city` and `id`. [Inside Airbnb downloads](https://insideairbnb.com/get-the-data/) · [Snapshot dates and counts by city](data/clean/city_summary.csv)

**To analyse the data in R, load the combined listings first.** In RStudio, set the working directory to the folder containing this README, `dashboard/`, `parts/` and `data/`. R can read the compressed CSV directly. Reading the listing and host IDs as text preserves all their digits.

```r
# Install readr once if needed: install.packages("readr")
library(readr)

listings <- read_csv(
  "data/clean/listings.csv.gz",
  col_types = cols(id = col_character(), host_id = col_character()),
  num_threads = 1,
  show_col_types = FALSE
)
table(listings$city)
```

The five counts sum to **206,435 listings** before task-specific filters. The combined table retains listings with missing prices or ratings, so individual charts can have smaller samples. For neighbourhood maps, aggregate by `area_id` and join to the boundary file using the same field. `price_local` is the nightly asking price in the city’s currency. For cross-city comparisons, `price_jpy` expresses prices in yen using the supplied exchange rates. [Boundaries](data/clean/neighbourhoods.geojson) · [Exchange rates](data/fx_rates.csv) · [Data definitions and filters](data/README.md)

## Rebuild in R

Rebuilding requires R and Pandoc. RStudio includes Pandoc. Run the commands below from the same project root used for the data example.

### Assemble the group dashboard

The group script reads the six supplied HTML pages and their source files. To rebuild the group dashboard as delivered, run the following command. It writes `dashboard/Group_Airbnb_Dashboard.html`.

```r
# Install once if needed
# install.packages(c("rmarkdown", "knitr", "htmltools", "base64enc"))
rmarkdown::render("dashboard/Group_Airbnb_Dashboard.Rmd", encoding = "UTF-8")
```

### Rebuild an individual part

After editing a chart, rebuild its member’s page first, then rerun the group command above. The individual dashboards use the following additional packages. Install the ones you need for the part you are rebuilding.

```r
install.packages(c(
  "flexdashboard", "htmlwidgets", "readr", "dplyr", "tidyr", "tidyselect",
  "tibble", "sf", "ggplot2", "scales", "ggiraph", "plotly", "leaflet",
  "jsonlite", "patchwork", "digest"
))
```

For **A, B, C and E**, open the dashboard Rmd in the member table and choose **Knit** in RStudio. Keep each source in its supplied folder. B uses its prepared Tokyo inputs and tables. C reads the shared listings and Tokyo boundaries, and uses the supplied preview for its linked views. E reads chart code from the adjacent `Part_E.Rmd`. [Part C build notes](parts/part-c/README.txt)

**Part D** embeds its Tokyo analysis data directly in the Rmd. Its source is in `Source/`, one folder below the HTML page used by the group dashboard. This command puts the rebuilt page in the correct folder.

```r
rmarkdown::render(
  "parts/part-d/Source/HaoShuaiZhang_2430026265_Dashboard_EN.Rmd",
  output_dir = normalizePath("parts/part-d"),
  encoding = "UTF-8"
)
```

**For Part F, choose the file that matches the output you want.**

| Output | File to run in RStudio with **Knit** |
| --- | --- |
| Part F’s page in the group dashboard | [PartF_Dashboard.Rmd][f]. After knitting, rerun the group assembly command above. |
| Full five-city analysis report | [Global_Airbnb_Host_Strategy.Rmd][f-analysis]. This version reads the supplied `data/` folder. Install `GGally` before knitting. |

[PartF.Rmd][f-original] is the author’s original source and uses the original data-folder layout. It is included for reference.

### Recreate the cleaned dataset (optional)

The prepared dataset above is ready for analysis. To repeat the cleaning process, place the group’s download manifest at `data/sources.csv` and the ten original downloads under `data/raw/<city>/`. From the `data/` folder, run `Rscript --vanilla preprocess.R`. The script verifies the downloaded files and rebuilds the listings, boundaries and city summary. It uses `readr`, `dplyr`, `jsonlite`, `stringi` and `digest`. [Preprocessing script](data/preprocess.R)

[a]: parts/part-a/Part_A_Dashboard.Rmd
[b]: parts/part-b/Part_B_Dashboard.Rmd
[b-analysis]: parts/part-b/Part_B_Location_and_Amenities.Rmd
[b-map]: parts/part-b/Question_1_Map.Rmd
[b-scripts]: parts/part-b/R
[b-data]: parts/part-b/data
[b-tables]: parts/part-b/tables
[c]: parts/part-c/Linked_Ratings/Tokyo_Ratings_Linked.Rmd
[c-analysis]: parts/part-c/analysis/WangLinchen_2430034067_Dashboard_EN.Rmd
[c-support]: parts/part-c/Linked_Ratings/support
[c-preview]: parts/part-c/Tokyo_C2_Map_Six_Ratings_Preview.html
[d]: parts/part-d/Source/HaoShuaiZhang_2430026265_Dashboard_EN.Rmd
[e]: parts/part-e/Part_E_Dashboard.Rmd
[e-analysis]: parts/part-e/Part_E.Rmd
[f]: parts/part-f/PartF_Dashboard.Rmd
[f-analysis]: parts/part-f/Global_Airbnb_Host_Strategy.Rmd
[f-original]: parts/part-f/PartF.Rmd
[f-report]: parts/part-f/PartF.html
