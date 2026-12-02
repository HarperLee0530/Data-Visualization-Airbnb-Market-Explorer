# Run from the PartB2 directory: Rscript build.R
# Optional Windows installations already present on the author's computer.
if (.Platform$OS.type == 'windows') {
  try(Sys.setlocale('LC_ALL','Chinese_China.utf8'),silent=TRUE)
  extra <- c('E:/CodexWeek11Library','E:/CodexRlibCopy')
  .libPaths(c(extra[dir.exists(extra)],.libPaths()))
  pandoc <- 'E:/RStudio/resources/app/bin/quarto/bin/tools'
  if (dir.exists(pandoc)) Sys.setenv(RSTUDIO_PANDOC=pandoc)
}
rmarkdown::render('Part_B_Location_and_Amenities.Rmd',encoding='UTF-8',quiet=TRUE)
rmarkdown::render('Question_1_Map.Rmd',output_file='map.html',output_dir='dashboard_assets',encoding='UTF-8',quiet=TRUE)
rmarkdown::render('Part_B_Dashboard.Rmd',encoding='UTF-8',quiet=TRUE)
