#' dsdi: Double-Seasonal Decomposition Imputation of Time Series
#'
#' Imputes missing values in series with a daily and a weekly cycle, such as
#' hourly or half-hourly records of air quality, traffic or electricity demand.
#'
#' * [dsdi()] decomposes a series and imputes its missing values, [na_dsdi()]
#'   returns only the completed series, and [autoplot()][autoplot.dsdi] and
#'   [augment()][augment.dsdi] show the result.
#' * [tune_bandwidth()] selects the two bandwidths of the method.
#' * [impute_series()] has nine other methods, and [benchmark_imputation()]
#'   compares methods on artificial gaps, which can also be drawn with
#'   [sample_gaps()]. [rank_methods()] and [paired_tests()] test the
#'   differences.
#' * [gap_summary()] describes the missing values of a series.
#' * [ar1_bridge()] imputes an autoregressive process in closed form.
#'
#' Start with `vignette("dsdi")`. The method is explained in
#' `vignette("method")`, and a comparison with other methods on air quality data
#' from Surabaya in `vignette("surabaya-imputation")` and
#' `vignette("surabaya-forecasts")`.
#'
#' @keywords internal
"_PACKAGE"

#' @importFrom stats setNames
NULL
