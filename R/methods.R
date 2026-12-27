#' Results of an imputation as data frames
#'
#' `augment()` returns the observed and imputed values with the components of
#' the decomposition, `glance()` one row with the characteristics of the fit.
#'
#' The limits `lower` and `upper` of the imputed values come from the
#' conditional variance of the remainder in [ar1_bridge()] and the normal
#' distribution, transformed back to the scale of the series. They do not
#' account for the uncertainty of the other components, and they hold for
#' single values, not for a whole gap.
#'
#' @param x,object Result of [dsdi()].
#' @param level Coverage of the limits, in percent.
#' @param ... Not used.
#' @return `augment()`: a data frame with the columns `time`, `observed`,
#'   `imputed` (the completed series), `missing`, `lower`, `upper`, `trend`,
#'   `daily`, `weekly` and `remainder`. The components are on the transformed
#'   scale; `lower` and `upper` are `NA` where the series is observed.
#'
#'   `glance()`: a data frame with one row.
#'
#'   `summary()`: an object that prints the fit with the standard deviations
#'   of the components.
#' @examples
#' no2 <- marylebone[marylebone$time >= as.POSIXct("2003-01-01", tz = "UTC"), ]
#' fit <- dsdi(no2$no2, period = c(24, 168), time = no2$time)
#' a <- augment(fit)
#' head(a[a$missing, c("time", "imputed", "lower", "upper")])
#' glance(fit)
#' summary(fit)
#' @name dsdi-methods
NULL

#' @rdname dsdi-methods
#' @export
augment.dsdi <- function(x, level = 95, ...) {
  .number(level, "level", 1, 99.9)
  miss <- is.na(x$x)
  z    <- x$trend + x$daily + x$weekly + x$remainder
  half <- stats::qnorm(0.5 + level / 200) * sqrt(x$variance)
  half[!miss] <- NA
  limit <- function(v) pmax(.back(v, x$scale, x$settings$transform), x$settings$lower)
  data.frame(time = if (is.null(x$time)) seq_along(x$x) else x$time, observed = x$x,
             imputed = as.numeric(x$imputed), missing = miss,
             lower = limit(z - half), upper = limit(z + half),
             trend = x$trend, daily = x$daily, weekly = x$weekly, remainder = x$remainder)
}

#' @rdname dsdi-methods
#' @export
glance.dsdi <- function(x, ...) {
  g <- gap_summary(x$x, x$period)
  data.frame(n = g$n, missing = g$missing, gaps = g$gaps, longest = g$longest,
             bandwidth_day = x$bandwidth[1],
             bandwidth_week = if (x$settings$weekly) x$bandwidth[2] else NA_real_,
             phi = x$phi, scale = x$scale)
}

#' @export
print.dsdi <- function(x, ...) {
  s <- x$settings
  g <- gap_summary(x$x, x$period)
  cat("Double-seasonal decomposition imputation\n")
  cat(sprintf("Series:     %d values, %d per day and %d per week\n", g$n, x$period[1], x$period[2]))
  if (g$missing)
    cat(sprintf("Missing:    %d values (%.1f%%) in %d gap%s, the longest of %d values\n",
                g$missing, g$percent, g$gaps, if (g$gaps > 1) "s" else "", g$longest))
  else
    cat("Missing:    none\n")
  cat(sprintf("Bandwidths: %g days for the daily profile, %s\n", x$bandwidth[1],
              if (s$weekly) sprintf("%g weeks for the weekly deviation", x$bandwidth[2])
              else "no weekly deviation"))
  cat(sprintf("Transform:  %s\n", if (s$transform == "log") sprintf("log(1 + x / %.4g)", x$scale)
              else "none"))
  cat(sprintf("Remainder:  %s\n",
              switch(s$remainder, ar1 = sprintf("AR(1) with coefficient %.3f", x$phi),
                     linear = "linear interpolation", none = "left out")))
  invisible(x)
}

#' @rdname dsdi-methods
#' @export
summary.dsdi <- function(object, ...) {
  obs <- !is.na(object$x)
  sds <- vapply(object[c("trend", "daily", "weekly", "remainder")],
                function(v) stats::sd(v[obs]), numeric(1))
  structure(list(fit = object, sd = sds), class = "summary.dsdi")
}

#' @export
print.summary.dsdi <- function(x, ...) {
  print(x$fit)
  cat("\nStandard deviations of the components at the observed values",
      if (x$fit$settings$transform == "log") "(log scale)", "\n")
  print(round(x$sd, 3))
  invisible(x)
}

#' @importFrom generics augment
#' @export
generics::augment

#' @importFrom generics glance
#' @export
generics::glance

#' @importFrom ggplot2 autoplot
#' @export
ggplot2::autoplot
