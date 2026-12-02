# Combine Inside Airbnb neighbourhood boundaries without simplifying their shapes.
prepare_boundaries <- function(root, output_dir = file.path(root, "clean")) {
  cities <- c("tokyo", "london", "new-york-city", "cape-town", "sydney")
  features <- list()
  keys <- list()

  clean_name <- function(value) {
    if (is.null(value) || is.na(value)) return(NA_character_)
    value <- trimws(enc2utf8(value))
    if (nzchar(value)) value else NA_character_
  }
  key_part <- function(value) {
    utils::URLencode(enc2utf8(value), reserved = TRUE, repeated = TRUE)
  }
  read_ring <- function(ring) {
    if (length(ring) < 4L || any(lengths(ring) != 2L)) {
      stop("Expected a closed ring of at least four longitude/latitude pairs.")
    }
    xy <- matrix(unlist(ring, use.names = FALSE), ncol = 2L, byrow = TRUE)
    if (!is.numeric(xy) || any(!is.finite(xy)) ||
        any(abs(xy[, 1L]) > 180) || any(abs(xy[, 2L]) > 90) ||
        !all(xy[1L, ] == xy[nrow(xy), ])) {
      stop("Found an invalid coordinate or an unclosed ring.")
    }
    xy
  }

  for (city in cities) {
    src <- file.path(root, "raw", city, "neighbourhoods.geojson")
    collection <- jsonlite::read_json(src, simplifyVector = FALSE)
    if (!identical(collection$type, "FeatureCollection") || !length(collection$features)) {
      stop("Expected a nonempty FeatureCollection in ", src)
    }
    for (feature in collection$features) {
      name <- clean_name(feature$properties$neighbourhood)
      group <- clean_name(feature$properties$neighbourhood_group)
      if (is.na(name)) stop("Missing neighbourhood name in ", src)
      area_id <- paste(city, if (is.na(group)) "" else key_part(group), key_part(name), sep = "/")
      coordinates <- feature$geometry$coordinates
      polygons <- switch(feature$geometry$type, Polygon = list(coordinates),
                         MultiPolygon = coordinates, stop("Unexpected geometry in ", src))
      if (!length(polygons) || any(lengths(polygons) == 0L)) {
        stop("Empty polygon in ", src)
      }
      polygons <- lapply(polygons, function(polygon) lapply(polygon, read_ring))
      if (is.null(features[[area_id]])) {
        properties <- list(city = city, neighbourhood = name,
                           neighbourhood_group = group, area_id = area_id)
        features[[area_id]] <- list(type = "Feature", properties = properties,
                                    geometry = list(type = "MultiPolygon", coordinates = polygons))
        keys[[area_id]] <- as.data.frame(properties, stringsAsFactors = FALSE)
      } else {
        # NYC can supply two separate islands/features for a single named neighbourhood.
        features[[area_id]]$geometry$coordinates <-
          c(features[[area_id]]$geometry$coordinates, polygons)
      }
    }
  }

  boundaries <- list(type = "FeatureCollection", features = unname(features))
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  dst <- file.path(output_dir, "neighbourhoods.geojson")
  stage <- tempfile(pattern = ".boundaries-", tmpdir = output_dir)
  on.exit(unlink(stage), add = TRUE)
  jsonlite::write_json(boundaries, stage, auto_unbox = TRUE, matrix = "rowmajor",
                       digits = NA, na = "null", null = "null")
  if (!file.rename(stage, dst)) stop("Could not replace ", dst)

  result <- do.call(rbind, unname(keys))
  rownames(result) <- NULL
  result
}
