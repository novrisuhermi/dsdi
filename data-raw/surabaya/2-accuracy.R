# Errors of the ten methods, five variants of dsdi() and imputeTS::na_seadec()
# on 270 sets of artificial gaps. About ten minutes.
source("data-raw/surabaya/setup.R")

bandwidth <- list("SUF 1" = c(14, 16), "SUF 6" = c(14, 16), "SUF 7" = c(28, 16))   # 1-bandwidth.R
gaps <- subset(surabaya_gaps, experiment == "accuracy")

surabaya_accuracy <- do.call(rbind, lapply(stations, function(s) {
  bw  <- bandwidth[[s]]
  fit <- function(...) { more <- list(...); function(x) do.call(na_dsdi, c(list(x, period), more)) }
  methods <- c(as.list(setNames(nm = c("MEAN", "MEDIAN", "LI", "SS-MEAN", "SS-MEDIAN", "SS-LI",
                                       "SEADEC", "MSTL-LI", "KALMAN", "Seas-AR"))), list(
    "no log transform"           = fit(bw, transform = "none"),
    "daily component only"       = fit(bw, weekly = FALSE),
    "static profiles"            = fit(c(Inf, Inf)),
    "no remainder model"         = fit(bw, remainder = "none"),
    "interpolation of remainder" = fit(bw, remainder = "linear"),
    "na_seadec" = function(x) pmax(imputeTS::na_seadec(ts(x, frequency = 48),
                                                       algorithm = "interpolation"), 0)))
  do.call(rbind, lapply(pollutants, function(p)
    cbind(station = s, pollutant = p,
          benchmark_imputation(series(s, p), period, methods, bandwidth = bw,
                               gaps = subset(gaps, station == s & pollutant == p)))))
}))
surabaya_accuracy$station   <- factor(surabaya_accuracy$station, stations)
surabaya_accuracy$pollutant <- factor(surabaya_accuracy$pollutant, pollutants)
surabaya_accuracy$kind <- factor(c(rep("method", 10), rep("variant", 5), "check")
                                 [as.integer(surabaya_accuracy$method)], c("method", "variant", "check"))
surabaya_accuracy <- surabaya_accuracy[c("station", "pollutant", "regime", "rate", "rep", "kind", "method",
                                         "n", "rmse", "mae", "nrmse", "seconds")]
save(surabaya_accuracy, file = "data/surabaya_accuracy.rda", compress = "xz")
