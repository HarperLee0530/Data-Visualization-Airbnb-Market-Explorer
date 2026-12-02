source("R/common.R",local=TRUE,encoding="UTF-8")
source("R/task05_06.R",local=TRUE,encoding="UTF-8")
source("R/task07.R",local=TRUE,encoding="UTF-8")
source("R/task08.R",local=TRUE,encoding="UTF-8")
run_part_b <- function(minimum_area_n=20L,minimum_group_n=5L) {
  for(folder in c("tables","figures")) dir.create(folder,showWarnings=FALSE)
  x<-readr::read_csv("data/tokyo_part_b.csv.gz",col_types=readr::cols(id=readr::col_character(),
    host_id=readr::col_character()),num_threads=1,show_col_types=FALSE,progress=FALSE)
  stopifnot(all(x$city=="tokyo"),!anyDuplicated(x$id),!anyNA(x$id),
    all(x$is_entire_for_two==(x$room_type=="Entire home/apt" & x$accommodates==2)))
  base<-x |> filter(is_entire_for_two,price_status=="positive",is.finite(price_local),price_local>0)
  geo<-sf::st_read("data/tokyo_neighbourhoods.geojson",quiet=TRUE)
  stopifnot(!anyDuplicated(geo$area_id),all(base$area_id %in% geo$area_id))
  counts<-data.frame(snapshot=unique(x$snapshot_date),raw_n=nrow(x),
    missing_price=sum(x$price_status=="missing"),positive_price=sum(x$price_status=="positive"),
    comparable_n=nrow(base),unknown_amenities=sum(is.na(base$has_kitchen)|is.na(base$has_washer)))
  save_table(counts,"sample_flow")
  a<-run_task05(base,geo,minimum_area_n)
  c<-run_task07(base,minimum_group_n)
  e<-run_task08(base,minimum_area_n)
  writeLines(capture.output(sessionInfo()),"tables/sessionInfo.txt")
  list(counts=counts,base=base,areas=a,washer=c,model=e)
}
