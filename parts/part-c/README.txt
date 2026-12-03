Tokyo Airbnb ratings dashboard

From the repository root, run:
  install.packages(c("rmarkdown", "knitr", "jsonlite", "sf", "dplyr"))  # first time only
  rmarkdown::render("parts/part-c/Linked_Ratings/Tokyo_Ratings_Linked.Rmd", encoding = "UTF-8")

RStudio supplies Pandoc. Keep the repository directory structure intact.
The build reads data/clean/listings.csv.gz, data/clean/neighbourhoods.geojson
and the original Tokyo census boundaries in tokyo_small_areas/estat.zip.

Figure 6.1–6.2: support/rating_bins.R counts the listings in 40 overall-score bins
and retains the six detail-score frequencies used when brushing the histogram.
Figure 6.3: the analysis Rmd draws the radar. The linked Rmd computes the hexagon
counts, Spearman correlations and regression lines; support/linked.js draws the linked panel.
Figure 6.4: the analysis Rmd draws the map. support/area_profiles.R matches listings
to areas and calculates the six box plots shown for the city, districts and towns.
Figures 6.5–6.6: the analysis Rmd draws the room-type profiles and amenity comparisons.

The analysis Rmd is in analysis/ and the linked Rmd and support/ are in Linked_Ratings/.
The reviewed preview supplies the widget layout and interaction code. Live basemaps need internet access.
