#' Established imputation methods
#'
#' Imputes a series with one of ten methods: the method of [dsdi()] and nine
#' established methods for comparison. `imputation_methods()` lists them.
#'
#' * `"Seas-AR"`: the method of [dsdi()].
#' * `"MEAN"`, `"MEDIAN"`: mean or median of the observed values.
#' * `"LI"`: linear interpolation, constant before the first and after the last
#'   observation.
#' * `"SS-MEAN"`, `"SS-MEDIAN"`, `"SS-LI"`: seasonal splitting. The values at
#'   the same time of the same day of the week form a series of their own, which
#'   is filled with its mean, its median or by linear interpolation. If a
#'   position of the week was never observed, the statistic of the whole series
#'   is used.
#' * `"SEADEC"`: seasonal decomposition. The gaps are interpolated, a constant
#'   daily profile is estimated by classical decomposition and removed, the
#'   adjusted series is interpolated and the profile is added back.
#'   `imputeTS::na_seadec()` works in the same way, with a robust STL
#'   decomposition.
#' * `"MSTL-LI"`: the same with the daily and weekly components of
#'   [forecast::mstl()].
#' * `"KALMAN"`: Kalman smoothing of an ARIMA(2,0,1) model, or of an AR(1)
#'   model if the estimation fails.
#'
#' `"LI"` and the three `"SS"` methods give the same results as
#' `na_interpolation()` and `na_seasplit()` of the package 'imputeTS'.
#'
#' @param x Numeric vector, `ts` or `msts` with missing values.
#' @param method One of the methods listed below.
#' @param period Number of observations per day and per week, as in [dsdi()].
#'   Not needed for `"MEAN"`, `"MEDIAN"`, `"LI"` and `"KALMAN"`.
#' @param lower Lower limit of the imputed values, for example `-Inf` for
#'   series that can be negative.
#' @param ... For `"Seas-AR"`: further arguments of [dsdi()].
#' @return `impute_series()` returns the completed series in the form of `x`.
#'   `imputation_methods()` returns a data frame with the names of the methods
#'   and a description.
#' @references
#' Bandara, K., Hyndman, R. J. and Bergmeir, C. (2025). MSTL: a seasonal-trend
#' decomposition algorithm for time series with multiple seasonal patterns.
#' *International Journal of Operational Research*, 52(1), 79-98.
#'
#' Moritz, S. and Bartz-Beielstein, T. (2017). imputeTS: time series missing
#' value imputation in R. *The R Journal*, 9(1), 207-218.
#' \doi{10.32614/RJ-2017-009}
#' @seealso [benchmark_imputation()]
#' @examples
#' imputation_methods()
#' x <- marylebone$no2[1:2000]
#' y <- impute_series(x, "SEADEC", period = c(24, 168))
#' sum(is.na(x))
#' anyNA(y)
#' @export
impute_series <- function(x, method = "Seas-AR", period = NULL, lower = 0, ...) {
  method <- match.arg(method, imputation_methods()$method)
  if (method == "Seas-AR") return(na_dsdi(x, period = period, lower = lower, ...))
  if (...length()) stop("Further arguments are only used by \"Seas-AR\".", call. = FALSE)
  y <- .series(x)
  .number(lower, "lower")
  if (!method %in% c("MEAN", "MEDIAN", "LI", "KALMAN")) {
    period <- .period(period, x)
    if (length(y) < 2 * period[2])
      stop("At least two weeks of data are needed.", call. = FALSE)
  }
  full <- switch(method,
    MEAN        = rep(mean(y, na.rm = TRUE), length(y)),
    MEDIAN      = rep(stats::median(y, na.rm = TRUE), length(y)),
    LI          = .interpolate(y),
    `SS-MEAN`   = .split_impute(y, period[2], function(v) rep(mean(v, na.rm = TRUE), length(v))),
    `SS-MEDIAN` = .split_impute(y, period[2], function(v) rep(stats::median(v, na.rm = TRUE), length(v))),
    `SS-LI`     = .split_impute(y, period[2], .interpolate),
    SEADEC      = .adjusted_interpolation(y, .classical_season(y, period[1])),
    `MSTL-LI`   = .adjusted_interpolation(y, .mstl_season(y, period)),
    KALMAN      = .arima_smooth(y))
  miss <- is.na(y)
  x[miss] <- pmax(full[miss], lower)
  x
}

#' @rdname impute_series
#' @export
imputation_methods <- function() {
  data.frame(
    method = c("Seas-AR", "MEAN", "MEDIAN", "LI", "SS-MEAN", "SS-MEDIAN", "SS-LI", "SEADEC",
               "MSTL-LI", "KALMAN"),
    description = c("double-seasonal decomposition with an AR(1) bridge", "mean", "median",
                    "linear interpolation", "seasonal splitting, mean", "seasonal splitting, median",
                    "seasonal splitting, linear interpolation",
                    "interpolation after removing a daily profile",
                    "interpolation after removing the MSTL seasonal components",
                    "Kalman smoothing of an ARIMA(2,0,1) model"))
}

# Fills the series of every position of the week separately
.split_impute <- function(y, period, fill) {
  out <- y
  for (k in seq_len(period)) {
    i <- seq(k, length(y), by = period)
    if (anyNA(y[i]) && !all(is.na(y[i]))) out[i] <- fill(y[i])
  }
  rest <- is.na(out)
  if (any(rest)) out[rest] <- fill(y)[rest]
  out
}

.adjusted_interpolation <- function(y, season) .interpolate(y - season) + season

.classical_season <- function(y, period)
  as.numeric(stats::decompose(stats::ts(.interpolate(y), frequency = period))$seasonal)

.mstl_season <- function(y, period) {
  fit <- forecast::mstl(forecast::msts(.interpolate(y), seasonal.periods = period))
  rowSums(fit[, grep("^Seasonal", colnames(fit)), drop = FALSE])
}

.arima_smooth <- function(y) {
  mu  <- mean(y, na.rm = TRUE)
  fit <- function(order) stats::arima(y - mu, order = order, include.mean = FALSE, method = "ML")
  m   <- tryCatch(fit(c(2, 0, 1)), error = function(e) fit(c(1, 0, 0)))
  s   <- stats::KalmanSmooth(y - mu, m$model, nit = -1L)$smooth
  as.numeric(s %*% m$model$Z) + mu
}
