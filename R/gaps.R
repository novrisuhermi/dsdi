#' Describe the gaps of a series
#'
#' @param x Numeric vector or `ts`, or a data frame, matrix or list of several
#'   series.
#' @param period Number of observations per day and per week, as in [dsdi()],
#'   or only the number per day. If it is given, the share of missing values in
#'   gaps longer than a day is computed.
#' @return A data frame with one row per series: `series`, the length `n`, the
#'   number and the percentage of `missing` values, the number of `gaps`, their
#'   `median` and `longest` length, and `percent_long`, the percentage of the
#'   missing values that lie in gaps longer than a day.
#' @examples
#' gap_summary(marylebone[c("no2", "o3")], period = c(24, 168))
#' @export
gap_summary <- function(x, period = NULL) {
  x <- .series_list(x)
  one <- function(v) {
    len <- .gap_lengths(v)
    k   <- length(len)
    data.frame(n = length(v), missing = sum(len), percent = 100 * mean(is.na(v)), gaps = k,
               median = if (k) floor(stats::median(len)) else 0, longest = if (k) max(len) else 0,
               percent_long = if (is.null(period)) NA_real_
                              else if (k) 100 * sum(len[len > period[1]]) / sum(len) else 0)
  }
  out <- do.call(rbind, lapply(x, one))
  rownames(out) <- NULL
  cbind(series = names(x), out)
}

.gap_lengths <- function(x) {
  r <- rle(is.na(x))
  r$lengths[r$values]
}

#' Artificial gaps
#'
#' `sample_gaps()` draws the positions of gaps in the observed stretches of a
#' series, so that imputation methods can be tested on values that are known.
#' The lengths are drawn uniformly from a range. A gap is accepted only if all
#' its values and one more value on each side are observed and not yet used, so
#' gaps never touch each other or a real gap. `gap_index()` turns the
#' positions into the indices of the removed values, and `gap_regimes()` gives
#' the ranges for short, medium and long gaps: up to two hours, up to one day
#' and up to one week.
#'
#' @param x Numeric vector or `ts`.
#' @param rate Share of the observed values to remove.
#' @param length Shortest and longest gap, in numbers of values.
#' @param seed Optional seed. The state of the random number generator is
#'   restored afterwards.
#' @param gaps Data frame with the columns `start` and `length`.
#' @param period Number of observations per day and per week, as in [dsdi()].
#' @return `sample_gaps()`: a data frame with the columns `start` and `length`.
#'   `gap_index()`: an integer vector. `gap_regimes()`: a named list of ranges.
#' @seealso [benchmark_imputation()], which uses these functions.
#' @examples
#' gap_regimes(c(24, 168))
#' g <- sample_gaps(marylebone$no2, rate = 0.1, length = c(3, 24), seed = 1)
#' head(g)
#' masked <- marylebone$no2
#' masked[gap_index(g)] <- NA
#' mean(is.na(masked))
#' @export
sample_gaps <- function(x, rate = 0.1, length = c(1, 1), seed = NULL) {
  x <- .series(x)
  .number(rate, "rate", 0, 0.9)
  if (!is.numeric(length) || length(length) != 2 || anyNA(length) || length[1] < 1 ||
      length[2] < length[1])
    stop("`length` must be the shortest and the longest gap, for example c(1, 4).", call. = FALSE)
  n <- base::length(x)
  if (n < length[2] + 2) stop("The series is shorter than the longest gap.", call. = FALSE)
  free   <- !is.na(x)
  target <- round(rate * sum(free))
  .with_seed(seed, {
    start <- len <- integer(0)
    removed <- tries <- 0
    while (removed < target && tries < 2e5) {
      tries <- tries + 1
      l <- length[1] + sample.int(length[2] - length[1] + 1, 1) - 1
      s <- 1 + sample.int(n - l - 1, 1)
      around <- (s - 1):(s + l)
      if (all(free[around])) {
        free[around] <- FALSE
        start <- c(start, s)
        len <- c(len, l)
        removed <- removed + l
      }
    }
    if (removed < target)
      warning(sprintf("Only %.1f%% of the observed values could be removed.",
                      100 * removed / sum(!is.na(x))), call. = FALSE)
    out <- data.frame(start = as.integer(start), length = as.integer(len))
    out <- out[order(out$start), ]
    rownames(out) <- NULL
    out
  })
}

#' @rdname sample_gaps
#' @export
gap_index <- function(gaps) {
  if (!is.data.frame(gaps) || !all(c("start", "length") %in% names(gaps)))
    stop("`gaps` must be a data frame with the columns `start` and `length`.", call. = FALSE)
  as.integer(rep(gaps$start, gaps$length) + sequence(gaps$length) - 1)
}

#' @rdname sample_gaps
#' @export
gap_regimes <- function(period) {
  period <- .period(period)
  short <- max(1, round(period[1] / 12))
  list(short = c(1, short), medium = c(short + 1, period[1]), long = c(period[1] + 1, period[2]))
}
