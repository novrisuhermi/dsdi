# Case study: imputing air quality data in Surabaya

The city of Surabaya, Indonesia, measures five air pollutants every half
hour at fixed stations. This case study describes the gaps and the
cycles of these records, compares
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) with
nine other imputation methods on artificial gaps, and takes the method
apart to see which components matter. The second part,
[`vignette("surabaya-forecasts")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-forecasts.md),
looks at the effect of the imputation on forecasts.

``` r

library(dsdi)
library(ggplot2)
theme_set(theme_minimal() + theme(panel.grid.minor = element_blank()))
```

## Data

The records are from three stations: SUF 1 in the city center (Taman
Prestasi), SUF 6 in the east (Wonorejo) and SUF 7 in the south
(Kebonsari). They run from 1 January 2018, 00:30, to midnight at the end
of 20 December 2018. The time stamp is the end of the half hour, so a
day consists of the 48 values from 00:30 to 24:00, and 1 January was a
Monday.

The records are not part of the package. They are only read in this
section and for the example at the end. The comparisons use the stored
results `surabaya_bandwidth` and `surabaya_accuracy`, and the scripts in
`data-raw/surabaya` of the
[repository](https://github.com/novrisuhermi/dsdi) repeat them with the
same gaps.

``` r

aqms <- read.csv(Sys.getenv("DSDI_SURABAYA"), check.names = FALSE)
names(aqms) <- gsub("_", " ", names(aqms))
time       <- seq(as.POSIXct("2018-01-01 00:30", tz = "UTC"), by = "30 min", length.out = nrow(aqms))
period     <- c(48, 336)
stations   <- c("SUF 1", "SUF 6", "SUF 7")
pollutants <- c("PM10", "NO2", "SO2", "CO", "O3")
suf1       <- setNames(aqms[paste("SUF 1", pollutants)], pollutants)
```

## Missing values

``` r

gaps <- gap_summary(suf1, period)
gaps[c("percent", "percent_long")] <- round(gaps[c("percent", "percent_long")], 1)
gaps
#>   series     n missing percent gaps median longest percent_long
#> 1   PM10 16992    7621    44.9  225      3    5623         80.1
#> 2    NO2 16992    2426    14.3  305      1    1263         83.0
#> 3    SO2 16992    1318     7.8  449      2      76          5.8
#> 4     CO 16992    1930    11.4  420      1     845         54.6
#> 5     O3 16992     474     2.8  340      1      11          0.0
```

The five pollutants at SUF 1 differ a lot. PM10 is missing almost half
of the time, with one gap of 5,623 half-hours (117 days). NO2 and CO
have gaps of several weeks, SO2 and O3 only short ones.

``` r

runs <- do.call(rbind, lapply(pollutants, function(p) {
  r   <- rle(is.na(suf1[[p]]))
  end <- cumsum(r$lengths)
  d   <- data.frame(pollutant = p, from = time[end - r$lengths + 1], to = time[end],
                    length = r$lengths)[r$values, ]
  d[d$length > 4, ]
}))
long <- data.frame(time = time, pollutant = rep(pollutants, each = length(time)),
                   value = unlist(suf1, use.names = FALSE))
long$pollutant <- factor(long$pollutant, pollutants)
runs$pollutant <- factor(runs$pollutant, pollutants)
ggplot(long) +
  geom_rect(aes(xmin = from, xmax = to, ymin = -Inf, ymax = Inf), runs, fill = "#c0392b", alpha = 0.3) +
  geom_line(aes(time, value), linewidth = 0.2, na.rm = TRUE) +
  facet_grid(vars(pollutant), scales = "free_y") +
  scale_x_datetime(date_breaks = "1 month", date_labels = "%b") +
  labs(x = NULL, y = "Concentration (CO in mg/m3, others in ug/m3)")
```

![Half-hourly series of five pollutants at SUF 1 with gaps longer than
two hours shaded](surabaya-imputation-fig-series-1.png)

plot of chunk series

In June the O3 values rise steadily without a daily cycle, which
suggests a fault of the instrument. They were left as recorded.

Short gaps are frequent in every series. Before December, more than nine
days in ten have at least one missing value for NO2, SO2, CO and O3, and
almost no period of two days is complete. A model that needs complete
input windows cannot be trained on such records without imputation.

``` r

before_december <- seq_len(334 * 48)
round(sapply(suf1, function(x) {
  missing <- is.na(x[before_december])
  days    <- colSums(matrix(missing, 48)) > 0
  windows <- diff(c(0, cumsum(missing)), lag = 96)
  c("days with missing values (%)" = 100 * mean(days),
    "complete two-day windows (%)" = 100 * mean(windows == 0))
}), 1)
#>                              PM10  NO2  SO2   CO   O3
#> days with missing values (%) 67.1 93.4 99.1 93.1 91.6
#> complete two-day windows (%) 26.6  0.0  0.3  0.7  0.6
```

## Daily and weekly cycles

The next figure shows the mean concentration at every half hour of the
week and the mean daily profile, repeated on all seven days. The two
lines are close together: the daily cycle dominates. They differ mainly
on weekends.

``` r

position <- rep_len(1:336, nrow(aqms))
cycles <- do.call(rbind, lapply(pollutants, function(p) {
  week <- tapply(suf1[[p]], position, mean, na.rm = TRUE)
  data.frame(pollutant = p, day = (1:336) / 48, week = as.numeric(week),
             daily = rep(rowMeans(matrix(week, 48)), 7))
}))
cycles$pollutant <- factor(cycles$pollutant, pollutants)
ggplot(cycles, aes(day)) +
  geom_line(aes(y = daily, color = "mean day, repeated"), linewidth = 0.4) +
  geom_line(aes(y = week, color = "mean week"), linewidth = 0.4) +
  facet_grid(vars(pollutant), scales = "free_y") +
  scale_x_continuous(breaks = 0:6 + 0.5, labels = c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")) +
  scale_color_manual(values = c("mean day, repeated" = "#e67e22", "mean week" = "#1f4e79")) +
  labs(x = NULL, y = NULL, color = NULL) + theme(legend.position = "bottom")
```

![Mean weekly profile of five pollutants and the repeated mean daily
profile](surabaya-imputation-fig-cycles-1.png)

plot of chunk cycles

The weekend effect is clearest in the morning. The table compares the
mean of 06:00 to 10:00 on Saturdays and Sundays with that of the working
days, in percent, with a 95% confidence interval from the means of the
single days.

``` r

date    <- rep(seq_len(354), each = 48)
weekday <- (seq_len(354) - 1) %% 7 + 1
morning <- rep(1:48 %in% 12:19, 354)
effect <- t(sapply(suf1, function(x) {
  daily   <- tapply(ifelse(morning, x, NA), date, function(v) if (sum(!is.na(v)) >= 4) mean(v, na.rm = TRUE) else NA)
  working <- mean(daily[weekday <= 5], na.rm = TRUE)
  change  <- function(k) {
    v  <- daily[weekday == k & !is.na(daily)]
    es <- 100 * (mean(v) / working - 1)
    half <- 196 * sd(v) / sqrt(length(v)) / working
    sprintf("%+.1f (%+.1f to %+.1f)", es, es - half, es + half)
  }
  c(Saturday = change(6), Sunday = change(7))
}))
print(effect, quote = FALSE)
#>      Saturday              Sunday
#> PM10 -0.4 (-46.1 to +45.4) -4.3 (-44.1 to +35.5)
#> NO2  +6.0 (-13.8 to +25.8) -19.8 (-33.3 to -6.3)
#> SO2  +23.0 (-1.2 to +47.2) -10.6 (-28.0 to +6.7)
#> CO   -4.0 (-18.8 to +10.7) -16.4 (-29.6 to -3.2)
#> O3   +2.0 (-21.3 to +25.3) +2.0 (-20.7 to +24.8)
```

NO2 and CO, both mostly from traffic, are 16 to 20% lower on Sunday
mornings. SO2 is higher on Saturdays, and PM10 and O3 show no clear
difference.

## Artificial gaps

For the comparison, values were removed from the observed stretches of
all 15 series. The gaps are short (1 to 4 values, up to two hours),
medium (5 to 48 values, up to a day) or long (49 to 336 values, up to a
week). Either 10% or 30% of the observed values were removed, three
times each, which gives 18 scenarios per series and 270 in all.
`surabaya_gaps` contains the positions.

``` r

accuracy_gaps <- subset(surabaya_gaps, experiment == "accuracy")
one <- subset(accuracy_gaps, station == "SUF 1" & pollutant == "NO2" & rate == 0.1 & rep == 1)
with(one, rbind(gaps = tapply(length, regime, base::length), values = tapply(length, regime, sum)))
#>        short medium long
#> gaps     619     79   23
#> values  1460   1460 1475
```

## Bandwidths

The two bandwidths of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) were
selected separately for every station, from the errors at the two other
stations, so that no station influences its own bandwidths. The errors
come from separate sets of gaps with 20% of the values.

``` r

grid <- function(target) aggregate(nrmse ~ day + week, subset(surabaya_bandwidth, station != target), mean)
sapply(stations, function(s) { g <- grid(s); unlist(g[which.min(g$nrmse), ]) })
#>            SUF 1      SUF 6      SUF 7
#> day   14.0000000 14.0000000 28.0000000
#> week  16.0000000 16.0000000 16.0000000
#> nrmse  0.5026328  0.5241095  0.5099834
ggplot(grid("SUF 1"), aes(factor(week), factor(day), fill = nrmse)) +
  geom_tile(color = "white") + geom_text(aes(label = sprintf("%.3f", nrmse)), size = 3) +
  scale_fill_gradient(low = "white", high = "#6baed6") +
  labs(x = "Bandwidth of the weekly deviation (weeks)", y = "Bandwidth of the\ndaily profile (days)", fill = "Error")
```

![Heat map of the imputation error at SUF 6 and SUF 7 for 16 pairs of
bandwidths](surabaya-imputation-fig-bandwidths-1.png)

plot of chunk bandwidths

A daily profile smoothed over two weeks to a month and a weekly
deviation smoothed over several months work best. The error changes
little between 14 and 28 days, and the worst pair is about a quarter
worse than the best.

## Accuracy

The table shows the RMSE at SUF 1 in the units of the measurements, and
the normalized error of all 15 series (RMSE divided by the standard
deviation of the series) by the length of the gaps.

``` r

methods <- subset(surabaya_accuracy, kind == "method")
methods$method <- droplevels(methods$method)
at_suf1 <- aggregate(rmse ~ method + pollutant, subset(methods, station == "SUF 1"), mean)
signif(xtabs(rmse ~ method + pollutant, at_suf1), 3)
#>            pollutant
#> method        PM10    NO2    SO2     CO     O3
#>   MEAN      32.800 17.100 27.400  0.516 29.500
#>   MEDIAN    34.000 18.100 27.600  0.552 30.000
#>   LI        20.200 11.900 26.900  0.340 12.800
#>   SS-MEAN   33.800 16.400 26.500  0.490 27.700
#>   SS-MEDIAN 34.000 17.100 26.800  0.523 27.400
#>   SS-LI     31.400 15.300 26.700  0.440 17.500
#>   SEADEC    20.200 10.900 26.700  0.300  9.840
#>   MSTL-LI   20.500 10.700 26.700  0.305  9.040
#>   KALMAN    20.400 11.500 21.600  0.337 12.400
#>   Seas-AR   18.900  9.090 20.700  0.270  8.420
by_length <- aggregate(nrmse ~ method + regime, methods, mean)
round(xtabs(nrmse ~ method + regime, by_length), 3)
#>            regime
#> method      short medium  long
#>   MEAN      0.985  0.969 1.010
#>   MEDIAN    1.024  1.001 1.042
#>   LI        0.301  0.735 1.021
#>   SS-MEAN   0.894  0.877 0.923
#>   SS-MEDIAN 0.918  0.901 0.943
#>   SS-LI     0.837  0.840 0.979
#>   SEADEC    0.292  0.618 0.877
#>   MSTL-LI   0.305  0.620 0.866
#>   KALMAN    0.293  0.674 0.904
#>   Seas-AR   0.309  0.534 0.691
```

``` r

shown <- aggregate(nrmse ~ method + regime + rate, methods, mean)
shown$method <- reorder(shown$method, -shown$nrmse)
ggplot(shown, aes(nrmse, method, color = method == "Seas-AR", shape = factor(100 * rate))) +
  geom_point() + facet_wrap(~regime) +
  scale_color_manual(values = c("grey30", "#c0392b"), guide = "none") +
  scale_shape_manual(values = c(1, 16)) +
  labs(x = "Normalized error", y = NULL, shape = "Removed (%)")
```

![Normalized error of ten methods for short, medium and long gaps, with
10 and 30 percent of the values
removed](surabaya-imputation-fig-regimes-1.png)

plot of chunk regimes

- In **short** gaps the five methods that use the neighboring values are
  within 6% of each other. The seasonal decomposition (SEADEC) is best,
  and [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
  (Seas-AR) is 5.7% behind it.
- In **medium** gaps the error of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) is
  14% smaller than that of the next best method, in **long** gaps 20%.
- Interpolation and the Kalman smoother get worse quickly as the gaps
  grow, because their values flatten out. The seasonal splits hardly
  depend on the length of the gaps, but they are never good: a value
  from another month does not know the level of the current week.

``` r

wide <- xtabs(nrmse ~ method + regime, by_length)
others <- wide[rownames(wide) != "Seas-AR", ]
data.frame(gaps = colnames(wide), best_other = rownames(others)[apply(others, 2, which.min)],
           change_with_dsdi = sprintf("%+.1f%%", 100 * (wide["Seas-AR", ] / apply(others, 2, min) - 1)))
#>     gaps best_other change_with_dsdi
#> 1  short     SEADEC            +5.7%
#> 2 medium     SEADEC           -13.6%
#> 3   long    MSTL-LI           -20.2%
```

Removing 30% instead of 10% of the values makes little difference:

``` r

with(subset(methods, method == "Seas-AR"), round(tapply(nrmse, rate, mean), 3))
#>   0.1   0.3
#> 0.503 0.519
```

## Are the differences significant?

``` r

ranks <- rank_methods(methods)
ranks
#> Average ranks of 10 methods in 270 scenarios (1 is best)
#>   Seas-AR    SEADEC   MSTL-LI    KALMAN        LI   SS-MEAN     SS-LI SS-MEDIAN
#>      2.14      2.89      3.52      3.69      5.13      6.40      6.73      7.27
#>      MEAN    MEDIAN
#>      8.11      9.13
#>
#> Friedman test: chi-squared = 1497.8, df = 9, p-value < 2.2e-16
#> Critical difference of the ranks (Nemenyi, 5% level): 0.82
autoplot(ranks)
```

![Average ranks of ten methods over 270
scenarios](surabaya-imputation-fig-ranks-1.png)

plot of chunk ranks

The Friedman test rejects the hypothesis that all methods are equally
accurate. The average rank of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
differs from that of every method except SEADEC by more than the
critical difference. The pairwise Wilcoxon tests, which also use the
size of the differences, separate it from all nine:

``` r

p <- paired_tests(methods)
cbind(p["competitor"], signif(p[-1], 3))
#>   competitor median_difference wins  p.value p.adjusted
#> 1       MEAN           -0.4570 97.8 1.02e-45   7.11e-45
#> 2     MEDIAN           -0.4940 98.9 8.31e-46   6.65e-45
#> 3         LI           -0.1130 76.3 4.90e-27   1.96e-26
#> 4    SS-MEAN           -0.3680 98.1 1.06e-45   7.11e-45
#> 5  SS-MEDIAN           -0.4050 98.5 1.10e-45   7.11e-45
#> 6      SS-LI           -0.3640 99.6 4.98e-46   4.48e-45
#> 7     SEADEC           -0.0530 68.9 1.02e-19   1.02e-19
#> 8    MSTL-LI           -0.0481 74.8 2.07e-22   6.22e-22
#> 9     KALMAN           -0.0777 72.6 3.30e-22   6.61e-22
```

The 18 scenarios of a series are not independent of each other, which
these tests ignore. Averaging them first leaves one error per series and
method, and 15 series to compare. The conclusion is the same:

``` r

by_series <- aggregate(nrmse ~ station + pollutant + method, methods, mean)
p <- paired_tests(by_series)
cbind(p["competitor"], better_in = p$wins * 15 / 100, signif(p["p.adjusted"], 2))
#>   competitor better_in p.adjusted
#> 1       MEAN        15    0.00055
#> 2     MEDIAN        15    0.00055
#> 3         LI        14    0.00055
#> 4    SS-MEAN        15    0.00055
#> 5  SS-MEDIAN        15    0.00055
#> 6      SS-LI        15    0.00055
#> 7     SEADEC        14    0.00055
#> 8    MSTL-LI        14    0.00061
#> 9     KALMAN        13    0.00061
```

At each of the three stations
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) has
the best average rank:

``` r

sapply(stations, function(s) round(rank_methods(subset(methods, station == s))$ranks[1:3], 2),
       simplify = FALSE)
#> $`SUF 1`
#> Seas-AR  SEADEC  KALMAN
#>    2.07    2.83    3.49
#>
#> $`SUF 6`
#> Seas-AR  SEADEC  KALMAN
#>    2.39    2.86    3.48
#>
#> $`SUF 7`
#> Seas-AR  SEADEC MSTL-LI
#>    1.98    2.97    3.37
```

## Which components matter?

Five variants of the method leave out or replace one component each.

``` r

variants <- subset(surabaya_accuracy, kind == "variant" | method == "Seas-AR")
variants$method <- droplevels(variants$method)
v <- xtabs(nrmse ~ method + regime, aggregate(nrmse ~ method + regime, variants, mean))
round(cbind(v, all = rowMeans(v)), 3)
#>                            short medium  long   all
#> Seas-AR                    0.309  0.534 0.691 0.511
#> no log transform           0.313  0.541 0.694 0.516
#> daily component only       0.293  0.526 0.682 0.500
#> static profiles            0.296  0.555 0.729 0.526
#> no remainder model         0.628  0.635 0.716 0.660
#> interpolation of remainder 0.305  0.558 0.769 0.544
```

- Without a model for the remainder the error in short gaps doubles,
  since the values next to the gap are then ignored.
- Interpolating the remainder linearly is as good as the autoregressive
  model in short gaps, but 11% worse in long ones, because the imputed
  values do not return to the profile.
- Profiles that stay the same all year are worse in medium and long
  gaps.
- The log transform helps a little.
- The weekly deviation does **not** help here. Without it the error is
  slightly smaller at every station and for every pollutant:

``` r

d <- subset(variants, method %in% c("Seas-AR", "daily component only"))
d$method <- droplevels(d$method)
change <- function(by) { m <- tapply(d$nrmse, list(d[[by]], d$method), mean); round(m[, "daily component only"] - m[, "Seas-AR"], 3) }
change("station")
#>  SUF 1  SUF 6  SUF 7
#> -0.006 -0.013 -0.014
change("pollutant")
#>   PM10    NO2    SO2     CO     O3
#> -0.019 -0.004 -0.009 -0.009 -0.012
```

There is only one value per week for each of the 336 positions, and at
these stations the weekend effect is small compared with the variation
from day to day. The profile of the week is then mostly noise. In the
example from London in
[`vignette("dsdi")`](https://novrisuhermi.github.io/dsdi/articles/dsdi.md),
with two years of data and a stronger weekend effect, the weekly
deviation does help. It is worth trying both models with
[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md).

## Seasonal decomposition in imputeTS

SEADEC in this package removes a daily profile from a classical
decomposition.
[`imputeTS::na_seadec()`](https://SteffenMoritz.github.io/imputeTS/reference/na_seadec.html)
uses a robust STL decomposition instead. On the same gaps it was
slightly less accurate, so SEADEC is the stronger representative of this
approach:

``` r

m <- subset(surabaya_accuracy, method %in% c("SEADEC", "na_seadec", "Seas-AR"))
round(tapply(m$nrmse, droplevels(m$method), mean), 3)
#>    SEADEC   Seas-AR na_seadec
#>     0.596     0.511     0.606
```

## An example

Four days in May with almost complete NO2 values, removed and imputed by
five methods:

``` r

gap    <- which(time >= as.POSIXct("2018-05-09 00:30", tz = "UTC"))[1] + 0:191
masked <- replace(suf1$NO2, gap, NA)
view   <- (gap[1] - 96):(gap[192] + 96)
example <- do.call(rbind, lapply(c("LI", "KALMAN", "SEADEC", "MSTL-LI", "Seas-AR"), function(m) {
  y <- impute_series(masked, m, period)
  e <- sqrt(mean((y - suf1$NO2)[gap]^2, na.rm = TRUE))
  data.frame(method = sprintf("%s: RMSE %.1f", m, e), time = time[view], measured = suf1$NO2[view],
             imputed = ifelse(view %in% gap, y[view], NA))
}))
example$method <- factor(example$method, unique(example$method))
ggplot(example, aes(time)) +
  geom_line(aes(y = measured), color = "grey60", linewidth = 0.3, na.rm = TRUE) +
  geom_line(aes(y = imputed), color = "#c0392b", linewidth = 0.5, na.rm = TRUE) +
  facet_wrap(~method, ncol = 1) + labs(x = NULL, y = "NO2 (ug/m3)")
```

![Four days of NO2 imputed by linear interpolation, the Kalman smoother,
SEADEC, MSTL-LI and Seas-AR, with the measured
values](surabaya-imputation-fig-example-1.png)

plot of chunk example

The components of the NO2 series in August, with gaps of 38 and 25 hours
in the last week:

``` r

fit <- dsdi(suf1$NO2, period, bandwidth = c(14, 16), time = time)
autoplot(fit, "components", range = as.POSIXct(c("2018-08-06", "2018-09-03"), tz = "UTC"))
```

![Log series of NO2 and its components in
August](surabaya-imputation-fig-components-1.png)

plot of chunk components

## Computing time

Mean time to impute one series of 16,992 values on one processor core,
in seconds:

``` r

round(tapply(methods$seconds, methods$method, mean), 3)
#>      MEAN    MEDIAN        LI   SS-MEAN SS-MEDIAN     SS-LI    SEADEC   MSTL-LI
#>     0.001     0.001     0.001     0.005     0.009     0.011     0.014     0.054
#>    KALMAN   Seas-AR
#>     0.129     0.054
```
