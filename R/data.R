#' Hourly air quality at Marylebone Road, London
#'
#' Hourly concentrations of nitrogen dioxide and ozone at the monitoring
#' station Marylebone Road, beside one of the busiest roads of central London,
#' in 2002 and 2003. The NO2 record has 70 gaps; the longest, in July and August
#' 2003, lasts 444 hours. The first value is from a Tuesday.
#'
#' @format A data frame with 17,520 rows and three columns:
#' \describe{
#'   \item{time}{start of the hour (UTC)}
#'   \item{no2, o3}{concentrations in parts per billion}
#' }
#' @source London Air Quality Archive, <https://www.londonair.org.uk>. Taken from
#'   the data set `mydata` of the package 'openair' (Copyright (c) openair
#'   authors, MIT license, <https://openair-project.github.io/openair/>).
#' @examples
#' gap_summary(marylebone[c("no2", "o3")], period = c(24, 168))
"marylebone"

#' Accuracy of imputation methods in Surabaya
#'
#' Results of a comparison of ten imputation methods on artificial gaps in the
#' half-hourly records of five pollutants at three air quality monitoring
#' stations in Surabaya, Indonesia, from 1 January to 20 December 2018. In every
#' series, 10% or 30% of the observed values were removed in short gaps (up to
#' two hours), medium gaps (up to one day) or long gaps (up to one week), three
#' times each: 270 scenarios in all. `vignette("surabaya-imputation")` presents
#' the comparison.
#'
#' The records themselves are not part of the package. The scripts that produced
#' the results are in the folder `data-raw/surabaya` of the repository.
#'
#' @format A data frame with 4,320 rows and twelve columns:
#' \describe{
#'   \item{station}{SUF 1 (Taman Prestasi), SUF 6 (Wonorejo) or SUF 7
#'     (Kebonsari)}
#'   \item{pollutant}{PM10, NO2, SO2, CO or O3}
#'   \item{regime, rate, rep}{length of the gaps, share of the observed values
#'     that was removed, and repetition}
#'   \item{kind}{`"method"` for the ten methods of [impute_series()],
#'     `"variant"` for five variants of [dsdi()] and `"check"` for
#'     `imputeTS::na_seadec()`}
#'   \item{method}{name of the method or variant}
#'   \item{n}{number of removed values}
#'   \item{rmse, mae}{errors, in mg/m3 for CO and in ug/m3 for the other
#'     pollutants}
#'   \item{nrmse}{RMSE divided by the standard deviation of the series}
#'   \item{seconds}{computing time on one processor core}
#' }
#' @seealso [surabaya_gaps] for the gaps, [surabaya_bandwidth] for the
#'   selection of the bandwidths
#' @examples
#' methods <- subset(surabaya_accuracy, kind == "method")
#' round(xtabs(nrmse ~ method + regime, aggregate(nrmse ~ method + regime, methods, mean),
#'             drop.unused.levels = TRUE), 3)
"surabaya_accuracy"

#' Errors of the bandwidths in Surabaya
#'
#' Errors of [dsdi()] with 16 pairs of bandwidths on artificial gaps in the 15
#' series described in [surabaya_accuracy]. In every series, 20% of the observed
#' values were removed in short, medium or long gaps, twice each. For every
#' station the pair with the smallest mean error at the two other stations was
#' used in the comparison of the methods.
#'
#' @format A data frame with 1,440 rows and the columns `station`, `pollutant`,
#'   `regime`, `rep`, `day` and `week` (the bandwidths) and `nrmse` (see
#'   [surabaya_accuracy]).
#' @examples
#' others <- subset(surabaya_bandwidth, station != "SUF 1")
#' round(xtabs(nrmse ~ day + week, aggregate(nrmse ~ day + week, others, mean)), 4)
"surabaya_bandwidth"

#' Artificial gaps of the comparisons in Surabaya
#'
#' Positions of the values that were removed from the 15 series described in
#' [surabaya_accuracy]. They were drawn once and stored, so that the comparisons
#' can be repeated with the same gaps, also with other methods.
#'
#' @format A data frame with 171,164 rows and the columns `experiment`
#'   (`"bandwidth"` for [surabaya_bandwidth] or `"accuracy"` for
#'   [surabaya_accuracy]), `station`, `pollutant`, `regime`, `rate`, `rep`,
#'   `start` (position of the first removed value; 1 is 00:30 on 1 January) and
#'   `length`.
#' @seealso [gap_index()], [benchmark_imputation()]
#' @examples
#' one <- subset(surabaya_gaps, experiment == "accuracy" & station == "SUF 1" &
#'                 pollutant == "NO2" & regime == "long" & rate == 0.1 & rep == 1)
#' one[c("start", "length")]
"surabaya_gaps"

#' Accuracy of day-ahead forecasts in Surabaya
#'
#' Errors of day-ahead forecasts of five pollutants at the station SUF 1 (see
#' [surabaya_accuracy]) for the 20 days from 1 to 20 December 2018. Seven
#' forecasting models were trained on the preceding months, with the missing
#' values imputed by five methods. At every forecast origin the imputation used
#' only the values up to that time. `vignette("surabaya-forecasts")` describes
#' the models and the results.
#'
#' @format A data frame with 175 rows and seven columns:
#' \describe{
#'   \item{pollutant}{PM10, NO2, SO2, CO or O3}
#'   \item{model}{Seasonal naive, TSR (time series regression), LightGBM, MLP,
#'     LSTM, TCN or TSR-LSTM}
#'   \item{imputation}{MEDIAN, LI, SEADEC, KALMAN or Seas-AR, see
#'     [impute_series()]}
#'   \item{n}{number of observed values in the test period}
#'   \item{rmse, mae}{errors, in mg/m3 for CO and in ug/m3 for the other
#'     pollutants}
#'   \item{seed_sd}{standard deviation of the RMSE between two random seeds of
#'     the neural networks, `NA` for the other models}
#' }
#' @seealso [surabaya_forecast_tests]
#' @examples
#' no2 <- subset(surabaya_forecasts, pollutant == "NO2")
#' round(xtabs(rmse ~ model + imputation, no2), 2)
"surabaya_forecasts"

#' Tests of the day-ahead forecasts in Surabaya
#'
#' Diebold-Mariano tests with the correction of Harvey, Leybourne and Newbold
#' that compare the forecasts in [surabaya_forecasts] obtained with the
#' imputation of [dsdi()] with those obtained with each other imputation, for
#' squared errors and a horizon of 48 half-hours.
#'
#' @format A data frame with 140 rows and the columns `pollutant`, `model`,
#'   `competitor`, `statistic` (negative values are in favor of [dsdi()]) and
#'   `p.value`.
#' @examples
#' with(subset(surabaya_forecast_tests, p.value < 0.05),
#'      table(competitor, better = ifelse(statistic < 0, "Seas-AR", "competitor")))
"surabaya_forecast_tests"
