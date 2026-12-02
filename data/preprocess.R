# Run from this folder: Rscript --vanilla preprocess.R
# Read listing IDs as strings throughout; valid current IDs can be 19 digits long.
suppressPackageStartupMessages(library(readr))
suppressPackageStartupMessages(library(dplyr))

args <- commandArgs(trailingOnly = FALSE)
script_arg <- grep("^--file=", args, value = TRUE)
root <- if (length(script_arg)) dirname(sub("^--file=", "", script_arg[1])) else "."
root <- normalizePath(root, winslash = "/", mustWork = TRUE)
source(file.path(root, "prepare_boundaries.R"), encoding = "UTF-8")

cities <- c(tokyo = "JPY", london = "GBP", "new-york-city" = "USD",
            "cape-town" = "ZAR", sydney = "AUD")
scores <- paste0("review_scores_", c("rating", "accuracy", "cleanliness", "checkin",
                                     "communication", "location", "value"))
numeric_fields <- c("latitude", "longitude", "accommodates", "bathrooms", "bedrooms",
                    "beds", "minimum_nights", "maximum_nights", "number_of_reviews",
                    "availability_30", "availability_60", "availability_90", "availability_365")
text_fields <- c("id", "host_id", "listing_url", "name", "last_scraped",
                 "neighbourhood_cleansed", "neighbourhood_group_cleansed",
                 "room_type", "property_type", "amenities", "first_review", "last_review")

read_chars <- function(path, ...) {
  read_csv(path, ..., col_types = cols(.default = col_character()), num_threads = 1,
           progress = FALSE, show_col_types = FALSE, na = "", name_repair = "check_unique")
}

# Amenities are JSON arrays. Classify distinct arrays once; empty/unreadable arrays
# have unknown coverage. "Kitchenette" and "Dishwasher" are distinct amenities.
amenity_flags <- function(raw) {
  distinct_values <- unique(raw)
  flags <- t(vapply(distinct_values, function(value) {
    if (is.na(value)) return(c("missing", NA, NA, NA))
    labels <- tryCatch(jsonlite::fromJSON(value), error = function(e) NULL)
    if (is.null(labels) || !startsWith(trimws(value), "["))
      return(c("invalid", NA, NA, NA))
    if (!length(labels)) return(c("empty", NA, NA, NA))
    if (!is.character(labels) || anyNA(labels)) return(c("invalid", NA, NA, NA))
    labels <- tolower(stringi::stri_trim_both(labels))
    c("listed", "kitchen" %in% labels, "kitchenette" %in% labels,
      any(grepl("^(?:(?:free|paid)\\s+)?(?:washer|washing machine)(?:$|\\s|[-–—])",
                labels, perl = TRUE)))
  }, character(4), USE.NAMES = FALSE))
  flags <- flags[match(raw, distinct_values), , drop = FALSE]
  tibble(amenities_status = flags[, 1], has_kitchen = as.logical(flags[, 2]),
         has_kitchenette = as.logical(flags[, 3]), has_washer = as.logical(flags[, 4]))
}

area_label <- function(s) stringi::stri_trim_both(stringi::stri_trans_nfc(s))

clean_city <- function(city, snapshot, fx, areas) {
  columns <- c(text_fields, numeric_fields, scores, "price")
  raw <- read_chars(file.path(root, "raw", city, "listings.csv.gz"),
                    col_select = all_of(columns))
  if (nrow(problems(raw))) stop("CSV structure requires inspection: ", city)
  n_raw <- nrow(raw)
  # Exact duplicate rows may be collapsed. Conflicting records for the same ID
  # require investigation; never silently pick one set of prices or reviews.
  bad_id <- is.na(raw$id) | !grepl("^[0-9]+$", raw$id)
  raw <- distinct(raw[!bad_id, ])
  if (anyDuplicated(raw$id)) stop("Conflicting records for a listing ID in ", city)
  raw$city <- city
  raw$snapshot_date <- snapshot
  raw$currency <- unname(cities[city])
  original_rating <- raw$review_scores_rating
  for (field in c(numeric_fields, scores)) {
    original <- raw[[field]]
    parsed <- suppressWarnings(as.numeric(original))
    if (any(!is.na(original) & !is.finite(parsed))) stop("Unexpected numeric text: ", city, "/", field)
    if (field %in% scores) parsed[parsed < 1 | parsed > 5] <- NA_real_
    raw[[field]] <- parsed
  }
  raw$rating_status <- case_when(is.na(original_rating) ~ "missing",
                                 is.na(raw$review_scores_rating) ~ "invalid", .default = "valid")
  p <- suppressWarnings(as.numeric(gsub("[$,[:space:]]", "", raw$price)))
  raw$price_status <- case_when(is.na(raw$price) ~ "missing", !is.finite(p) ~ "invalid",
                                p <= 0 ~ "nonpositive", .default = "positive")
  raw$price_local <- ifelse(raw$price_status == "positive", p, NA_real_)
  raw$price_jpy <- round(raw$price_local * fx, 2)
  raw$price <- NULL
  raw <- bind_cols(raw, amenity_flags(raw$amenities))
  raw$is_entire_for_two <- raw$room_type %in% "Entire home/apt" & raw$accommodates %in% 2
  raw$eligible_rating <- !is.na(raw$price_local) & !is.na(raw$review_scores_rating) &
    !is.na(raw$number_of_reviews) & raw$number_of_reviews >= 5
  raw$rating_exact_490 <- raw$review_scores_rating == 4.90
  raw$high_rating_490 <- raw$review_scores_rating >= 4.90
  known_limits <- !is.na(raw$minimum_nights) & !is.na(raw$maximum_nights) &
    raw$minimum_nights >= 1 & raw$minimum_nights <= raw$maximum_nights
  raw$within_3_night_limits <- ifelse(known_limits,
    raw$minimum_nights <= 3 & raw$maximum_nights >= 3, NA)

  local_areas <- areas[areas$city == city, ]
  names_in_sources <- area_label(raw$neighbourhood_cleansed)
  area_names <- area_label(local_areas$neighbourhood)
  index <- match(names_in_sources, area_names)
  ambiguous <- names_in_sources %in% area_names[duplicated(area_names)]
  if (any(ambiguous)) {
    keys <- paste(area_names, area_label(local_areas$neighbourhood_group), sep = "\t")
    lookup <- paste(names_in_sources[ambiguous],
                    area_label(raw$neighbourhood_group_cleansed[ambiguous]), sep = "\t")
    index[ambiguous] <- match(lookup, keys)
  }
  raw$area_id <- local_areas$area_id[index]
  raw <- relocate(raw, city, snapshot_date, id, host_id, area_id, currency, price_local,
                  price_jpy, price_status, is_entire_for_two, eligible_rating)
  good_price <- !is.na(raw$price_local)
  comparable <- raw$is_entire_for_two & good_price
  rated_two <- raw$is_entire_for_two & raw$eligible_rating
  summary <- tibble(city = city, snapshot_date = snapshot, currency = unname(cities[city]),
    raw_rows = n_raw, clean_rows = nrow(raw), invalid_id = sum(bad_id),
    identical_duplicates_removed = n_raw - sum(bad_id) - nrow(raw),
    positive_price = sum(good_price), missing_price = sum(raw$price_status == "missing"),
    invalid_price = sum(raw$price_status == "invalid"), nonpositive_price = sum(raw$price_status == "nonpositive"),
    missing_rating_all_rows = sum(raw$rating_status == "missing"),
    invalid_rating_all_rows = sum(raw$rating_status == "invalid"), eligible_rating = sum(raw$eligible_rating),
    positive_price_entire_for_two = sum(comparable),
    missing_rating_in_priced_entire_for_two = sum(comparable & raw$rating_status == "missing"),
    invalid_rating_in_priced_entire_for_two = sum(comparable & raw$rating_status == "invalid"),
    rated_entire_for_two_5plus = sum(rated_two), exact_490_in_rated_two = sum(rated_two & raw$rating_exact_490, na.rm = TRUE),
    three_night_priced_entire_for_two = sum(comparable & raw$within_3_night_limits, na.rm = TRUE),
    unknown_night_limits_in_priced_two = sum(comparable & is.na(raw$within_3_night_limits)),
    amenities_unknown = sum(raw$amenities_status != "listed"), unmatched_boundary = sum(is.na(raw$area_id)))
  list(listings = raw, summary = summary)
}

run <- function() {
  manifest <- read_chars(file.path(root, "sources.csv"))
  if (nrow(manifest) != 10L || anyDuplicated(manifest$relative_path)) stop("Incomplete raw manifest")
  for (i in seq_len(nrow(manifest))) {
    path <- file.path(root, manifest$relative_path[i])
    if (!file.exists(path) || digest::digest(file = path, algo = "sha256") != manifest$sha256[i])
      stop("Missing or changed raw input: ", manifest$relative_path[i])
  }
  rates <- read_chars(file.path(root, "fx_rates.csv"))
  rates$jpy_per_unit <- as.numeric(rates$jpy_per_unit)
  stopifnot(!anyDuplicated(rates$currency), all(cities %in% rates$currency),
            all(is.finite(rates$jpy_per_unit) & rates$jpy_per_unit > 0),
            length(unique(rates$rate_date)) == 1L, rates$jpy_per_unit[rates$currency == "JPY"] == 1)
  manifest <- manifest[manifest$file_name == "listings.csv.gz", ]
  stopifnot(!anyDuplicated(manifest$city), setequal(manifest$city, names(cities)))

  # Generate and validate everything before publishing into the project directory.
  stage <- tempfile("airbnb-build-", tmpdir = root)
  dir.create(stage)
  on.exit(unlink(stage, recursive = TRUE), add = TRUE)
  areas <- prepare_boundaries(root, output_dir = stage)
  stopifnot(!anyNA(areas$area_id), !anyDuplicated(areas$area_id))
  results <- lapply(names(cities), function(city) {
    message("Preparing ", city)
    snapshot <- manifest$snapshot_date[match(city, manifest$city)]
    fx <- rates$jpy_per_unit[match(cities[[city]], rates$currency)]
    clean_city(city, snapshot, fx, areas)
  })
  listings <- bind_rows(lapply(results, "[[", "listings"))
  totals <- bind_rows(lapply(results, "[[", "summary"))
  stopifnot(!anyDuplicated(listings[c("city", "id")]), sum(totals$clean_rows) == nrow(listings))
  write_csv(listings, file.path(stage, "listings.csv.gz"), na = "", num_threads = 1)
  write_csv(totals, file.path(stage, "city_summary.csv"), na = "", num_threads = 1)
  output <- file.path(root, "clean")
  dir.create(output, showWarnings = FALSE)
  products <- c("listings.csv.gz", "neighbourhoods.geojson", "city_summary.csv")
  # Replace only these generated files. Roll back if an open file prevents a move.
  saved <- moved <- character()
  tryCatch({
    for (name in products) {
      final <- file.path(output, name)
      if (file.exists(final)) {
        if (!file.rename(final, file.path(stage, paste0(name, ".previous")))) stop("File in use: ", final)
        saved <- c(saved, name)
      }
      if (!file.rename(file.path(stage, name), final)) stop("Could not publish: ", final)
      moved <- c(moved, name)
    }
  }, error = function(e) {
    for (name in moved) unlink(file.path(output, name))
    for (name in saved) file.rename(file.path(stage, paste0(name, ".previous")), file.path(output, name))
    stop(e)
  })
  message("Wrote ", nrow(listings), " listings across ", nrow(totals), " cities to ", output)
}
run()
