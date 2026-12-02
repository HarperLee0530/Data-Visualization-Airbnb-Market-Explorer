# Run from PartB2. Creates only the separate Chinese report.
if (.Platform$OS.type == 'windows') {
  try(Sys.setlocale('LC_ALL','Chinese_China.utf8'),silent=TRUE)
  extra <- c('E:/CodexWeek11Library','E:/CodexRlibCopy')
  .libPaths(c(extra[dir.exists(extra)],.libPaths()))
  pandoc <- 'E:/RStudio/resources/app/bin/quarto/bin/tools'
  if (dir.exists(pandoc)) Sys.setenv(RSTUDIO_PANDOC=pandoc)
}
rmarkdown::render('Part_B_Location_and_Amenities_CN.Rmd',encoding='UTF-8',quiet=TRUE)
