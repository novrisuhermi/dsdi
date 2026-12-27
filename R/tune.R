#' Select the bandwidths
#'
#' Tries pairs of bandwidths for [dsdi()] on artificial gaps and returns the
#' mean error of every pair. To judge the method fairly, use other series than
#' the one that will be imputed, such as the records of other stations or of an
#' earlier year. With several series the errors are normalized by the standard
#' deviation of each series and averaged.
#'
#' @param series Numeric vector, or a data frame, matrix or list of series.
#' @param period Number of observations per day and per week, as in [dsdi()].
#' @param day,week Bandwidths to try for the daily profile (in days) and for
#'   the weekly deviation (in weeks).
#' @param rate Share of the observed values to remove.
#' @param gaps Optional data frame with the gaps to use instead of random ones,
#'   with the columns `series`, `regime`, `rate`, `rep`, `start` and `length`,
#'   where `series` has the names of the series.
#' @param ... Further arguments of [dsdi()], such as `transform`.
#' @inheritParams benchmark_imputation
#' @return An object of class `dsdi_tuning`, a data frame with the columns
#'   `day`, `week` and `nrmse`. The attribute `best` has the pair with the
#'   smallest error, in the form of the argument `bandwidth` of [dsdi()], and
#'   the attribute `errors` the errors in every set of gaps. [autoplot()] shows
#'   the errors as a heat map.
#' @examples
#' past <- marylebone$no2[marylebone$time < as.POSIXct("2003-01-01", tz = "UTC")]
#' \donttest{
#' tuned <- tune_bandwidth(past, c(24, 168), day = c(7, 14, 28), week = c(4, 8, 16),
#'                         seed = 1)
#' tuned
#' attr(tuned, "best")
#' }
#' @export
tune_bandwidth <- function(series, period = NULL, day = c(3.5, 7, 14, 28), week = c(2, 4, 8, 16),
                           regimes = gap_regimes(period), rate = 0.2, reps = 2, seed = NULL,
                           gaps = NULL, ...) {
  period <- .period(period, series)
  series <- .series_list(series)
  pairs  <- expand.grid(week = week, day = day)[c("day", "week")]
  if (!is.null(gaps) && !"series" %in% names(gaps)) {
    if (length(series) > 1) stop("`gaps` must have the column `series`.", call. = FALSE)
    gaps$series <- names(series)
  }
  errors <- .with_seed(seed, do.call(rbind, lapply(names(series), function(s) {
    y <- series[[s]]
    g <- if (is.null(gaps)) .draw_gaps(y, regimes, rate, reps, NULL) else gaps[gaps$series == s, ]
    if (!nrow(g)) stop(sprintf("`gaps` has no gaps for the series \"%s\".", s), call. = FALSE)
    do.call(rbind, lapply(seq_len(nrow(pairs)), function(i) {
      b <- benchmark_imputation(y, period, "Seas-AR", gaps = g,
                                bandwidth = c(pairs$day[i], pairs$week[i]), ...)
      cbind(series = s, pairs[i, ], b[c("regime", "rate", "rep", "nrmse")], row.names = NULL)
    }))
  })))
  .tuning(errors)
}

.tuning <- function(errors) {
  grid <- stats::aggregate(nrmse ~ week + day, errors, mean)[c("day", "week", "nrmse")]
  best <- grid[which.min(grid$nrmse), ]
  structure(grid, class = c("dsdi_tuning", "data.frame"), errors = errors,
            best = c(best$day, best$week))
}

#' @export
print.dsdi_tuning <- function(x, digits = 4, ...) {
  best <- attr(x, "best")
  cat("Mean normalized error of the imputation by bandwidth\n")
  cat("(rows: daily profile, in days; columns: weekly deviation, in weeks)\n\n")
  print(round(stats::xtabs(nrmse ~ day + week, x), digits), ...)
  if (!is.null(best)) cat(sprintf("\nSmallest error: bandwidth = c(%g, %g)\n", best[1], best[2]))
  invisible(x)
}
