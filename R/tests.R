#' Rank tests for the comparison of imputation methods
#'
#' `rank_methods()` ranks the methods in every scenario, that is, every set of
#' artificial gaps, and tests with the Friedman test whether all methods are
#' equally accurate. Two methods differ at the 5% level (Nemenyi test) if
#' their average ranks differ by more than the critical difference.
#' `paired_tests()` compares one method with each of the others by the Wilcoxon
#' signed-rank test and adjusts the p-values with Holm's method.
#'
#' The tests assume that the scenarios are independent. Several sets of gaps in
#' the same series are not. If there are several series, compare the methods
#' also on the mean errors of the series, with one row per series (see the
#' examples).
#'
#' @param x Result of [benchmark_imputation()], or any data frame with a column
#'   `method`, the column `value` and columns that identify the scenario; or a
#'   matrix with one row per scenario and one column per method.
#' @param value Name of the column with the error.
#' @param reference Name of the method that is compared with the others.
#' @return `rank_methods()`: an object of class `dsdi_ranks`, a list with the
#'   average `ranks` (1 is best), the `statistic`, degrees of freedom `df` and
#'   `p.value` of the Friedman test, the numbers `n` of scenarios and `k` of
#'   methods, and the `critical_difference`. [autoplot()] shows the ranks.
#'
#'   `paired_tests()`: a data frame with one row per competitor: the
#'   `median_difference` of the errors (negative values are in favor of
#'   `reference`), `wins`, the percentage of the scenarios in which `reference`
#'   has the smaller error, and the p-values, raw and adjusted.
#' @references
#' Demsar, J. (2006). Statistical comparisons of classifiers over multiple data
#' sets. *Journal of Machine Learning Research*, 7, 1-30.
#' @examples
#' methods <- subset(surabaya_accuracy, kind == "method")
#' rank_methods(methods)
#' paired_tests(methods)
#'
#' # one row per series
#' by_series <- aggregate(nrmse ~ station + pollutant + method, methods, mean)
#' paired_tests(by_series)
#' @export
rank_methods <- function(x, value = "nrmse") {
  e  <- .error_matrix(x, value)
  k  <- ncol(e)
  n  <- nrow(e)
  if (k < 3) stop("At least three methods are needed.", call. = FALSE)
  f  <- stats::friedman.test(e)
  cd <- stats::qtukey(0.95, k, Inf) / sqrt(2) * sqrt(k * (k + 1) / (6 * n))
  structure(list(ranks = sort(rowMeans(apply(e, 1, rank))), statistic = unname(f$statistic),
                 df = unname(f$parameter), p.value = f$p.value, n = n, k = k,
                 critical_difference = cd), class = "dsdi_ranks")
}

#' @rdname rank_methods
#' @export
paired_tests <- function(x, reference = "Seas-AR", value = "nrmse") {
  e <- .error_matrix(x, value)
  if (!reference %in% colnames(e))
    stop(sprintf("There is no method \"%s\".", reference), call. = FALSE)
  others <- setdiff(colnames(e), reference)
  out <- do.call(rbind, lapply(others, function(m) {
    d <- e[, reference] - e[, m]
    data.frame(competitor = m, median_difference = stats::median(d), wins = 100 * mean(d < 0),
               p.value = stats::wilcox.test(e[, reference], e[, m], paired = TRUE,
                                            exact = nrow(e) < 50 && !anyDuplicated(abs(d)) && all(d != 0),
                                            correct = FALSE)$p.value)
  }))
  out$p.adjusted <- stats::p.adjust(out$p.value, "holm")
  out
}

#' @export
print.dsdi_ranks <- function(x, ...) {
  cat(sprintf("Average ranks of %d methods in %d scenarios (1 is best)\n", x$k, x$n))
  print(round(x$ranks, 2))
  cat(sprintf("\nFriedman test: chi-squared = %.1f, df = %d, p-value %s\n", x$statistic, x$df,
              if (x$p.value < 2.2e-16) "< 2.2e-16" else paste("=", format(x$p.value, digits = 3))))
  cat(sprintf("Critical difference of the ranks (Nemenyi, 5%% level): %.2f\n", x$critical_difference))
  invisible(x)
}

# Errors as a matrix with one row per scenario and one column per method
.error_matrix <- function(x, value) {
  if (is.data.frame(x)) {
    if (!all(c("method", value) %in% names(x)))
      stop(sprintf("`x` must have the columns `method` and `%s`.", value), call. = FALSE)
    id <- setdiff(names(x), c("method", value, "kind", "n", "rmse", "mae", "nrmse", "seconds"))
    if (!length(id)) stop("`x` has no columns that identify the scenario.", call. = FALSE)
    scenario <- do.call(paste, c(lapply(x[id], as.character), sep = "\r"))
    method   <- if (is.factor(x$method)) droplevels(x$method) else factor(x$method, unique(x$method))
    if (anyDuplicated(paste(scenario, method, sep = "\r")))
      stop("Some scenarios have more than one error for a method.", call. = FALSE)
    x <- tapply(x[[value]], list(scenario, method), function(v) v)
  }
  if (!is.matrix(x) || !is.numeric(x) || is.null(colnames(x)))
    stop("`x` must be a data frame of errors or a numeric matrix with column names.", call. = FALSE)
  if (anyNA(x)) stop("Every method needs an error in every scenario.", call. = FALSE)
  x
}
