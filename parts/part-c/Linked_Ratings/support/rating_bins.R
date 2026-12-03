rating_bins <- function(listings) {
  dimensions <- c("accuracy", "cleanliness", "checkin", "communication", "location", "value")
  labels <- c("Accuracy", "Cleanliness", "Check-in", "Communication", "Location", "Value")
  overall <- listings$review_scores_rating
  eligible <- which(listings$city == "tokyo" & listings$rating_status == "valid" &
                    listings$number_of_reviews >= 5 & is.finite(overall) &
                    overall >= 1 & overall <= 5)
  overall <- overall[eligible]
  scores <- listings[eligible, paste0("review_scores_", dimensions), drop = FALSE]

  # Integer hundredths keep boundary scores in the correct 0.10-wide bin.
  # Include 5.00 in the last bin, alongside 4.90 through 4.99.
  bin <- pmin(40L, 1L + (as.integer(round(overall * 100)) - 100L) %/% 10L)
  rows_by_bin <- split(seq_along(bin), factor(bin, levels = seq_len(40L)))

  score_counts <- function(values) {
    values <- values[is.finite(values) & values >= 1 & values <= 5]
    counts <- tabulate(as.integer(round(values * 100)), nbins = 500L)
    observed <- which(counts > 0L)
    # The renderer consumes alternating score (in hundredths) and frequency.
    as.integer(rbind(observed, counts[observed]))
  }

  bins <- lapply(unname(rows_by_bin), function(rows) {
    frequencies <- lapply(unname(scores), function(column) score_counts(column[rows]))
    list(n = length(rows), scores = frequencies)
  })
  list(names = labels, overallMedian = stats::median(overall), bins = bins)
}
