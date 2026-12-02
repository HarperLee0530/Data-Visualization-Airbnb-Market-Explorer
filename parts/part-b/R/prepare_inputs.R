# Optional refresh from the group's cleaned master; run from Part.B.
prepare_inputs <- function(master_dir = "../Airbnb五城数据/clean") {
  fields <- c("city", "snapshot_date", "id", "host_id", "area_id", "neighbourhood_cleansed",
              "room_type", "accommodates", "bedrooms", "price_local", "price_status",
              "amenities_status", "has_kitchen", "has_washer", "is_entire_for_two")
  x <- readr::read_csv(file.path(master_dir, "listings.csv.gz"),
    col_select = tidyselect::all_of(fields),
    col_types = readr::cols(id = readr::col_character(), host_id = readr::col_character()),
    num_threads = 1, show_col_types = FALSE, progress = FALSE)
  x <- dplyr::filter(x, city == "tokyo")
  stopifnot(nrow(x) > 0, !anyDuplicated(x$id), !anyNA(x$id))
  dir.create("data", showWarnings = FALSE)
  readr::write_csv(x, "data/tokyo_part_b.csv.gz", na = "")
  geo <- jsonlite::read_json(file.path(master_dir, "neighbourhoods.geojson"))
  geo$features <- Filter(function(f) identical(f$properties$city, "tokyo"), geo$features)
  stopifnot(all(x$area_id %in% vapply(geo$features, function(f) f$properties$area_id, "")))
  jsonlite::write_json(geo, "data/tokyo_neighbourhoods.geojson", auto_unbox = TRUE, digits = NA)
  files <- c("data/tokyo_part_b.csv.gz","data/tokyo_neighbourhoods.geojson")
  manifest <- list(source=master_dir,city="tokyo",snapshot=unique(x$snapshot_date),
    files=lapply(files,function(f) list(file=basename(f),bytes=file.info(f)$size,
      sha256=digest::digest(file=f,algo="sha256"))))
  jsonlite::write_json(manifest,"data/input_manifest.json",auto_unbox=TRUE,pretty=TRUE)
  invisible(nrow(x))
}
if (sys.nframe() == 0L) prepare_inputs()
