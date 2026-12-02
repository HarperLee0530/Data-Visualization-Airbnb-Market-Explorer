# Airbnb Market Explorer

Download and open [the group dashboard HTML](dashboard/Group_Airbnb_Dashboard.html) in a browser. The navigation follows the A to F sequence, with the existing map pages next to their owners. The live map basemaps need internet access.

| Part | Source and assets |
| --- | --- |
| A | [Tokyo supply and prices](parts/part-a/) |
| B | [Tokyo location, amenities and prices](parts/part-b/) |
| C | [Tokyo guest ratings](parts/part-c/) |
| D | [Tokyo prices and ratings](parts/part-d/) |
| E | [Tokyo and London prices](parts/part-e/) |
| F | [Five-city host strategy](parts/part-f/) |

## Build

Keep the repository structure intact. With R, Pandoc and the R packages used by the individual parts installed, open the relevant dashboard Rmd in RStudio and choose **Knit**. Part C's entry point is `parts/part-c/Linked_Ratings/Tokyo_Ratings_Linked.Rmd`. Its project includes the reviewed preview used by its original build.

From the repository root, run `rmarkdown::render("dashboard/Group_Airbnb_Dashboard.Rmd")` to assemble the six supplied dashboard HTML pages. The assembly preserves each part's charts and widget code. The copy under `parts/part-d/group-version/` is the Part D snapshot used in the group dashboard.

The shared [cleaned data](data/) supports the individual analyses and is separate from their HTML outputs.
