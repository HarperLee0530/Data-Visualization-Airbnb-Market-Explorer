Tokyo Airbnb ratings dashboard
Keep the directory structure from the repository. Open Linked_Ratings/Tokyo_Ratings_Linked.Rmd in RStudio and click Knit.
Alternatively, set the R working directory to the extracted root and run:
  install.packages(c("rmarkdown","knitr","jsonlite"))  # first time only
  rmarkdown::render("Linked_Ratings/Tokyo_Ratings_Linked.Rmd", encoding="UTF-8")
RStudio supplies Pandoc. The cleaned CSV comes from the repository's data/clean directory. Keep the preview HTML and support directory relative to the dashboard source.
The build reuses the reviewed dashboard HTML for its existing widgets and computes the linked density chart, regression and Spearman statistics from the CSV in R. Custom JavaScript implements linked selection and zoom. Internet access is needed for live map tiles.
analysis/ contains the earlier flexdashboard R analysis for reference, not the build entry point.
