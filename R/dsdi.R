#' Double-seasonal decomposition imputation
#'
#' Decomposes a series with a daily and a weekly cycle into a trend, a daily
#' profile, a weekly deviation and a remainder, and imputes its missing values.
#' The method is called Seas-AR, a seasonal decomposition with an
#' autoregressive bridge. `dsdi()` returns the decomposition and the
#' imputation; `na_dsdi()` returns only the completed series.
#'
#' The series is imputed in four steps, which `vignette("method")` explains in
#' detail:
#'
#' 1. The series is transformed to `log(1 + x / m)`, where `m` is the median
#'    of the observed values.
#' 2. The transformed series is split into a trend (a centered moving average
#'    over one week), a daily profile and a deviation of every day of the week
#'    from that profile. The profiles are smoothed across days and weeks with
#'    Gaussian kernels, so they may change over the year. Only observed values
#'    enter the averages. The components are updated in turn, `passes` times.
#' 3. The missing values of the remainder are imputed with [ar1_bridge()].
#' 4. The sum of the components is transformed back.
#'
#' In a short gap the imputed values follow the neighboring observations. In a
#' long gap the remainder fades out and the imputed values follow the trend and
#' the daily and weekly profiles of the surrounding weeks.
#'
#' Cycles are counted from the first value of the series, which need not be at
#' midnight or on a Monday. The time stamps must be regular: missing times have
#' to be present with the value `NA`.
#'
#' @param x Numeric vector, `ts` or [msts][forecast::msts] object with missing
#'   values.
#' @param period Number of observations per day and per week, for example
#'   `c(24, 168)` for hourly and `c(48, 336)` for half-hourly data. Other
#'   pairs of nested cycles are possible, as long as the second period is a
#'   multiple of the first. Not needed for an `msts` object with two seasonal
#'   periods.
#' @param bandwidth Bandwidths of the kernels: the first for the daily profile,
#'   in days, the second for the weekly deviation, in weeks. `Inf` gives a
#'   profile that is the same over the whole series. [tune_bandwidth()] selects
#'   the bandwidths from data.
#' @param weekly If `FALSE`, the model has no weekly deviation.
#' @param transform `"log"` (default), or `"none"` for a decomposition on the
#'   original scale.
#' @param remainder Imputation of the remainder: `"ar1"` (default) for
#'   [ar1_bridge()], `"linear"` for linear interpolation, or `"none"` to leave
#'   it out, so that the imputed values are the sum of the other components.
#' @param passes Number of times the components are updated.
#' @param lower Lower limit of the imputed values. Use `-Inf` together with
#'   `transform = "none"` for a series that can be negative.
#' @param time Optional vector of time stamps, used by [autoplot()] and
#'   [augment()].
#' @param ... For `na_dsdi()`: arguments passed to `dsdi()`.
#' @return `dsdi()` returns an object of class `dsdi`, a list with
#'   \item{imputed}{the completed series, with the attributes of `x`}
#'   \item{x, time}{the series as a numeric vector, and the time stamps}
#'   \item{transformed}{the transformed series}
#'   \item{trend, daily, weekly, remainder}{the components on the transformed
#'     scale, the remainder with its missing values imputed}
#'   \item{variance}{conditional variance of the imputed remainder, 0 at
#'     observed values and `NA` if `remainder` is not `"ar1"`}
#'   \item{phi, scale}{the autoregressive coefficient of the remainder and the
#'     scale `m` of the transform}
#'   \item{period, bandwidth, settings}{the arguments used}
#'
#'   Use [augment()][augment.dsdi] for a data frame of the results,
#'   [autoplot()][autoplot.dsdi] for graphics and [summary()] for an overview.
#'   `na_dsdi()` returns the completed series in the form of `x`.
#' @seealso [impute_series()] for other imputation methods,
#'   [benchmark_imputation()] to compare them.
#' @examples
#' no2 <- marylebone$no2[marylebone$time >= as.POSIXct("2003-01-01", tz = "UTC")]
#' fit <- dsdi(no2, period = c(24, 168))
#' fit
#'
#' completed <- na_dsdi(no2, period = c(24, 168))
#' anyNA(completed)
#' @export
dsdi <- function(x, period = NULL, bandwidth = c(14, 16), weekly = TRUE,
                 transform = c("log", "none"), remainder = c("ar1", "linear", "none"),
                 passes = 3, lower = 0, time = NULL) {
  transform <- match.arg(transform)
  remainder <- match.arg(remainder)
  y <- .series(x)
  n <- length(y)
  period <- .period(period, x)
  .flag(weekly, "weekly")
  .number(passes, "passes", 1)
  .number(lower, "lower")
  if (!is.numeric(bandwidth) || length(bandwidth) != 2 || anyNA(bandwidth) || any(bandwidth <= 0))
    stop("`bandwidth` must be two positive numbers (days, weeks).", call. = FALSE)
  if (!is.null(time) && length(time) != n)
    stop("`time` must have one value for every value of `x`.", call. = FALSE)
  if (n < 2 * period[2])
    stop(sprintf("The series has %d values, but at least two weeks (%d values) are needed.",
                 n, 2 * period[2]), call. = FALSE)
  if (transform == "log" && any(y < 0, na.rm = TRUE))
    warning("Negative values enter the decomposition as 0. ",
            "Use `transform = \"none\"` for a series that can be negative.", call. = FALSE)

  m <- stats::median(y, na.rm = TRUE)
  if (m <= 0) m <- mean(abs(y), na.rm = TRUE)
  if (m == 0) m <- 1
  z   <- if (transform == "log") log1p(pmax(y, 0) / m) else y / m
  dec <- .decompose(z, period, bandwidth, weekly, passes)
  r   <- dec$remainder
  phi <- .estimate_phi(r)
  variance <- rep(NA_real_, n)
  if (remainder == "ar1") {
    bridge   <- ar1_bridge(r, phi)
    r        <- bridge$x
    variance <- bridge$variance
  } else if (remainder == "linear") {
    r <- .interpolate(r)
  } else {
    r[is.na(r)] <- 0
  }

  miss    <- is.na(y)
  imputed <- x
  zhat    <- (dec$trend + dec$daily + dec$weekly + r)[miss]
  imputed[miss] <- pmax(.back(zhat, m, transform), lower)
  structure(
    list(imputed = imputed, x = y, time = time, transformed = z, trend = dec$trend,
         daily = dec$daily, weekly = dec$weekly, remainder = r, variance = variance,
         phi = phi, scale = m, period = period, bandwidth = bandwidth,
         settings = list(weekly = weekly, transform = transform, remainder = remainder,
                         passes = passes, lower = lower)),
    class = "dsdi")
}

.back <- function(z, m, transform) if (transform == "log") m * expm1(z) else m * z

#' @rdname dsdi
#' @export
na_dsdi <- function(x, ...) dsdi(x, ...)$imputed
