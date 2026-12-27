#' Compare imputation methods on artificial gaps
#'
#' Removes values from a series, imputes them with several methods and measures
#' the errors. All methods get the same gaps.
#'
#' @param x Numeric vector, `ts` or `msts`. Its own missing values are never
#'   used to measure an error.
#' @param period Number of observations per day and per week, as in [dsdi()].
#' @param methods Names of methods from [imputation_methods()], or a named list
#'   whose elements are such names or functions that take a series with missing
#'   values and return it completed.
#' @param regimes Named list with the shortest and longest gap of every regime,
#'   see [gap_regimes()].
#' @param rates Shares of the observed values to remove.
#' @param reps Number of random sets of gaps for each regime and rate.
#' @param seed Optional seed for the gaps.
#' @param gaps Optional data frame with the gaps to use instead of random ones,
#'   with the columns `regime`, `rate`, `rep`, `start` and `length`.
#' @param ... Arguments of [dsdi()] for the method `"Seas-AR"`, for example
#'   `bandwidth`.
#' @return A data frame with one row for every regime, rate, repetition and
#'   method: the number `n` of removed values, the root mean squared error
#'   `rmse`, the mean absolute error `mae`, the normalized error `nrmse` (the
#'   RMSE divided by the standard deviation of the observed series) and the
#'   computing time in `seconds`.
#' @seealso [rank_methods()] and [paired_tests()] for tests of the differences.
#' @examples
#' no2 <- marylebone$no2[marylebone$time < as.POSIXct("2002-07-01", tz = "UTC")]
#' b <- benchmark_imputation(no2, c(24, 168), methods = c("Seas-AR", "LI", "SEADEC"),
#'                           rates = 0.1, reps = 2, seed = 1)
#' aggregate(nrmse ~ method + regime, b, mean)
#' @export
benchmark_imputation <- function(x, period = NULL, methods = imputation_methods()$method,
                                 regimes = gap_regimes(period), rates = c(0.1, 0.3), reps = 3,
                                 seed = NULL, gaps = NULL, ...) {
  y <- .series(x)
  period <- .period(period, x)
  methods <- .method_functions(methods, period, ...)
  if (is.null(gaps)) {
    gaps <- .draw_gaps(y, regimes, rates, reps, seed)
  } else if (!is.data.frame(gaps) || !all(c("regime", "rate", "rep", "start", "length") %in% names(gaps))) {
    stop("`gaps` must have the columns `regime`, `rate`, `rep`, `start` and `length`.", call. = FALSE)
  }
  id  <- unique(gaps[c("regime", "rate", "rep")])
  out <- list()
  for (i in seq_len(nrow(id))) {
    g <- gaps[gaps$regime == id$regime[i] & gaps$rate == id$rate[i] & gaps$rep == id$rep[i], ]
    index  <- gap_index(g)
    masked <- y
    masked[index] <- NA
    for (m in names(methods)) {
      time <- system.time(filled <- as.numeric(methods[[m]](masked)))[["elapsed"]]
      if (length(filled) != length(y))
        stop(sprintf("Method \"%s\" returned %d values instead of %d.", m, length(filled), length(y)),
             call. = FALSE)
      out[[length(out) + 1]] <- cbind(id[i, ], method = m, n = length(index),
                                      imputation_error(y, filled, index), seconds = time)
    }
  }
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  out$regime <- factor(out$regime, unique(as.character(id$regime)))
  out$method <- factor(out$method, names(methods))
  out
}

#' Error of imputed values
#'
#' @param truth The series before values were removed.
#' @param estimate The completed series.
#' @param index Indices of the removed values, see [gap_index()].
#' @return A data frame with one row: `rmse`, `mae` and `nrmse`, the RMSE
#'   divided by the standard deviation of the observed values of `truth`.
#' @examples
#' x <- marylebone$no2[1:2000]
#' i <- gap_index(sample_gaps(x, rate = 0.1, length = c(3, 24), seed = 1))
#' masked <- x
#' masked[i] <- NA
#' imputation_error(x, na_dsdi(masked, period = c(24, 168)), i)
#' @export
imputation_error <- function(truth, estimate, index) {
  truth <- .series(truth, "truth")
  e     <- as.numeric(estimate)[index] - truth[index]
  sd    <- sqrt(mean((truth - mean(truth, na.rm = TRUE))^2, na.rm = TRUE))
  rmse  <- sqrt(mean(e^2))
  data.frame(rmse = rmse, mae = mean(abs(e)), nrmse = rmse / sd)
}

.method_functions <- function(methods, period, ...) {
  if (is.character(methods)) methods <- stats::setNames(as.list(methods), methods)
  if (!is.list(methods) || !length(methods) || is.null(names(methods)) || any(names(methods) == ""))
    stop("`methods` must be a vector of method names or a named list.", call. = FALSE)
  extra <- list(...)
  lapply(methods, function(m) {
    if (is.function(m)) return(m)
    m <- match.arg(m, imputation_methods()$method)
    more <- if (m == "Seas-AR") extra
    function(v) do.call(impute_series, c(list(v, m, period), more))
  })
}

.draw_gaps <- function(y, regimes, rates, reps, seed) {
  if (!is.list(regimes) || is.null(names(regimes)))
    stop("`regimes` must be a named list, see gap_regimes().", call. = FALSE)
  .with_seed(seed, {
    design <- expand.grid(rep = seq_len(reps), rate = rates, regime = names(regimes),
                          stringsAsFactors = FALSE)
    do.call(rbind, lapply(seq_len(nrow(design)), function(i) {
      d <- design[i, ]
      cbind(d[c("regime", "rate", "rep")], sample_gaps(y, d$rate, regimes[[d$regime]]),
            row.names = NULL)
    }))
  })
}
