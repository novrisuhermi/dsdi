# Errors of 16 pairs of bandwidths on artificial gaps in all 15 series, and the
# pair selected for every station on the other two. About three minutes.
source("data-raw/surabaya/setup.R")

all_series <- unlist(lapply(stations, function(s)
  sapply(paste(s, pollutants), function(v) aqms[[v]], simplify = FALSE)), recursive = FALSE)
gaps <- subset(surabaya_gaps, experiment == "bandwidth")
gaps$series <- paste(gaps$station, gaps$pollutant)

surabaya_bandwidth <- attr(tune_bandwidth(all_series, period, gaps = gaps), "errors")
surabaya_bandwidth$station   <- factor(sub(" [^ ]+$", "", surabaya_bandwidth$series), stations)
surabaya_bandwidth$pollutant <- factor(sub("^.* ", "", surabaya_bandwidth$series), pollutants)
surabaya_bandwidth <- surabaya_bandwidth[c("station", "pollutant", "regime", "rep", "day", "week", "nrmse")]

selected <- sapply(stations, function(s) {
  g <- aggregate(nrmse ~ week + day, subset(surabaya_bandwidth, station != s), mean)
  unlist(g[which.min(g$nrmse), c("day", "week")])
})
print(selected)
save(surabaya_bandwidth, file = "data/surabaya_bandwidth.rda", compress = "xz")
