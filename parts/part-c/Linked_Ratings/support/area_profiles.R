# Figure 6.4. Assign listing coordinates to the original census polygons before
# display simplification. A town match must be unique within the recorded district.
match_rating_towns <- function(sample, districts, town_archive) {
  town_path <- paste0("/vsizip/", normalizePath(town_archive, winslash = "/"), "/r2ka13.shp")
  towns <- sf::st_read(town_path, options = "ENCODING=CP932", quiet = TRUE)
  towns <- sf::st_transform(sf::st_make_valid(towns), 6677)
  towns <- towns[!is.na(towns$S_NAME) & !is.na(towns$CITY_NAME), ]
  towns$town_id <- paste0(towns$PREF, towns$CITY, "-", towns$S_AREA)
  towns <- dplyr::summarise(dplyr::group_by(towns, town_id, CITY_NAME, S_NAME), .groups = "drop")

  bounds <- sf::st_bbox(districts)
  bounds["ymin"] <- 35
  mainland <- suppressWarnings(sf::st_crop(districts, bounds))
  mainland <- sf::st_transform(mainland, 6677)
  parents <- sf::st_intersects(sf::st_point_on_surface(sf::st_geometry(towns)), mainland)
  towns$parent <- vapply(parents, function(index) {
    if (length(index) == 1L) mainland$area_id[index] else NA_character_
  }, character(1))
  towns <- towns[!is.na(towns$parent), ]

  within_map <- which(sample$latitude >= 35 & sample$latitude <= 36.5 &
                      sample$longitude >= 138 & sample$longitude <= 141 & !is.na(sample$area_id))
  matched <- rep(NA_character_, nrow(sample))
  if (length(within_map)) {
    points <- sf::st_as_sf(sample[within_map, , drop = FALSE], coords = c("longitude", "latitude"), crs = 4326)
    hits <- sf::st_intersects(sf::st_transform(points, 6677), towns)
    matched[within_map] <- vapply(seq_along(hits), function(i) {
      candidates <- hits[[i]]
      candidates <- candidates[towns$parent[candidates] == sample$area_id[within_map[i]]]
      if (length(candidates) == 1L) towns$town_id[candidates] else NA_character_
    }, character(1))
  }
  list(ids = towns$town_id, matched = matched)
}

area_profiles <- function(listings, district_file, town_archive) {
  dimension_ids <- c("accuracy", "cleanliness", "checkin", "communication", "location", "value")
  labels <- c("Accuracy", "Cleanliness", "Check-in", "Communication", "Location", "Value")
  columns <- paste0("review_scores_", dimension_ids)
  sample_rows <- which(listings$city == "tokyo" & listings$rating_status == "valid" &
                       listings$number_of_reviews >= 5 & listings$review_scores_location >= 1 &
                       listings$review_scores_location <= 5)
  sample <- as.data.frame(listings[sample_rows, c("area_id", "latitude", "longitude", columns)])
  districts <- sf::st_read(district_file, quiet = TRUE)
  districts <- districts[startsWith(districts$area_id, "tokyo//"), "area_id"]
  districts <- sf::st_transform(sf::st_make_valid(districts), 4326)
  towns <- match_rating_towns(sample, districts, town_archive)

  # The widget reads n, quartiles, observed Tukey whiskers, distinct outliers, min and max.
  box_stats <- function(scores) {
    scores <- sort(scores[is.finite(scores) & scores >= 1 & scores <= 5])
    if (!length(scores)) return(list(0L, NULL, NULL, NULL, NULL, NULL, I(numeric()), NULL, NULL))
    q <- unname(stats::quantile(scores, c(0.25, 0.50, 0.75), type = 7))
    iqr <- q[3] - q[1]
    # Keep observations exactly on a fence inside it despite binary floating-point rounding.
    lower <- round(q[1] - 1.5 * iqr, 10)
    upper <- round(q[3] + 1.5 * iqr, 10)
    inside <- scores >= lower & scores <= upper
    list(length(scores), q[1], q[2], q[3], min(scores[inside]), max(scores[inside]),
         I(unique(scores[!inside])), min(scores), max(scores))
  }
  profile <- function(rows) {
    list(n = length(rows), stats = unname(lapply(sample[columns], function(x) box_stats(x[rows]))))
  }
  group_profiles <- function(membership, ids) {
    groups <- split(seq_len(nrow(sample)), factor(membership, levels = sort(unique(ids))))
    lapply(groups, profile)
  }
  list(dimensions = unname(Map(function(id, label) list(id = id, label = label), dimension_ids, labels)),
       city = profile(seq_len(nrow(sample))),
       districts = group_profiles(sample$area_id, districts$area_id),
       towns = group_profiles(towns$matched, towns$ids))
}
