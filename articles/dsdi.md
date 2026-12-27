# Get started with dsdi

dsdi imputes missing values in series with a daily and a weekly cycle.
This vignette fills two years of hourly NO2 concentrations from
Marylebone Road in London, checks how accurate the result is, and
selects the bandwidths of the method.

``` r

library(dsdi)
library(ggplot2)
```

## The gaps

``` r

gap_summary(marylebone[c("no2", "o3")], period = c(24, 168))
#>   series     n missing  percent gaps median longest percent_long
#> 1    no2 17520     684 3.904110   70      2     444     82.01754
#> 2     o3 17520     585 3.339041  217      1     173     53.33333
```

About 4% of the NO2 values are missing. Most of the 70 gaps last one or
two hours, but four fifths of the missing values are in gaps longer than
a day, and one gap in the summer of 2003 lasts 444 hours, more than 18
days.

## Imputation

[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) needs
the series and the number of observations per day and per week. The
series has to be regular, with `NA` for the missing hours. The time
stamps are optional and only used in plots and tables.

``` r

period <- c(24, 168)
fit <- dsdi(marylebone$no2, period, time = marylebone$time)
fit
#> Double-seasonal decomposition imputation
#> Series:     17520 values, 24 per day and 168 per week
#> Missing:    684 values (3.9%) in 70 gaps, the longest of 444 values
#> Bandwidths: 14 days for the daily profile, 16 weeks for the weekly deviation
#> Transform:  log(1 + x / 45)
#> Remainder:  AR(1) with coefficient 0.839
```

``` r

utc <- function(x) as.POSIXct(x, tz = "UTC")
autoplot(fit, range = utc(c("2003-07-07", "2003-08-25"))) + labs(y = "NO2 (ppb)")
```

![NO2 in July and August 2003 with an imputed gap of 18 days in red; the
imputed values have a daily and a weekly cycle](dsdi-fig-series-1.png)

plot of chunk series

The imputed values (red) have the daily cycle of the surrounding weeks,
with lower peaks on weekends, and their level leads from one side of the
gap to the other. The band shows where 95% of the single values are
expected if the trend and the profiles are right.

[`na_dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
returns only the completed series, in the form of the input:

``` r

completed <- na_dsdi(marylebone$no2, period)
sum(is.na(marylebone$no2))
#> [1] 684
sum(is.na(completed))
#> [1] 0
```

[`augment()`](https://generics.r-lib.org/reference/augment.html) returns
everything as a data frame:

``` r

a <- augment(fit)
head(a[a$missing, c("time", "imputed", "lower", "upper")], 4)
#>                    time  imputed    lower    upper
#> 63  2002-01-03 14:00:00 49.22391 36.26385 64.25087
#> 64  2002-01-03 15:00:00 49.31377 36.34135 64.35506
#> 372 2002-01-16 11:00:00 59.98690 47.30013 74.41749
#> 710 2002-01-30 13:00:00 50.18363 37.09156 65.36365
```

## Components

The method splits the log series into a trend, a daily profile, a
deviation of every day of the week from this profile, and a remainder.

``` r

autoplot(fit, "components", range = utc(c("2003-07-07", "2003-08-25")))
```

![The log series and its trend, daily profile, weekly deviation and
remainder in July and August 2003](dsdi-fig-components-1.png)

plot of chunk components

Inside the gap the trend is interpolated, the two profiles come from the
weeks before and after it, and the remainder fades to zero within a few
hours.
[`vignette("method")`](https://novrisuhermi.github.io/dsdi/articles/method.md)
explains the steps.

## How accurate is it?

The true values in the gaps are unknown, so the accuracy is measured on
observed values that are removed on purpose.
[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md)
does this for gaps of up to two hours (short), up to a day (medium) and
up to a week (long), and gives every method the same gaps. The error
`nrmse` is the root mean squared error divided by the standard deviation
of the series. Here the bandwidths are selected on the year 2002, and
the methods are compared on 2003.

``` r

past   <- marylebone$no2[marylebone$time <  utc("2003-01-01")]
recent <- marylebone$no2[marylebone$time >= utc("2003-01-01")]
tuned  <- tune_bandwidth(past, period, day = c(7, 14, 28, 56), week = c(4, 8, 16, 32),
                         reps = 3, seed = 1)
tuned
#> Mean normalized error of the imputation by bandwidth
#> (rows: daily profile, in days; columns: weekly deviation, in weeks)
#>
#>     week
#> day       4      8     16     32
#>   7  0.6586 0.6441 0.6358 0.6328
#>   14 0.6519 0.6378 0.6298 0.6270
#>   28 0.6499 0.6361 0.6283 0.6254
#>   56 0.6503 0.6367 0.6289 0.6261
#>
#> Smallest error: bandwidth = c(28, 32)
```

``` r

errors <- benchmark_imputation(recent, period, seed = 2, bandwidth = attr(tuned, "best"))
means  <- aggregate(nrmse ~ method + regime, errors, mean)
round(xtabs(nrmse ~ method + regime, means), 3)
#>            regime
#> method      short medium  long
#>   Seas-AR   0.351  0.603 0.789
#>   MEAN      0.986  0.998 0.942
#>   MEDIAN    0.995  0.999 0.954
#>   LI        0.353  0.791 1.019
#>   SS-MEAN   0.881  0.886 0.833
#>   SS-MEDIAN 0.888  0.895 0.846
#>   SS-LI     1.088  1.078 1.048
#>   SEADEC    0.347  0.663 0.900
#>   MSTL-LI   0.355  0.664 0.897
#>   KALMAN    0.353  0.752 0.906
```

In short gaps all methods that use the neighboring values are about
equally good. In longer gaps they differ: linear interpolation (LI) and
the Kalman smoother draw almost flat lines, the seasonal splits (SS)
ignore the level of the series at the time of the gap, and dsdi
(Seas-AR) has the smallest errors.
[`?impute_series`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md)
describes the methods, and each of them can be used directly:

``` r

y <- impute_series(marylebone$no2, "SEADEC", period)
```

Any function that completes a series can take part in the comparison:

``` r

last_week <- function(x) {
  for (i in which(is.na(x))) x[i] <- if (i > 168) x[i - 168] else mean(x, na.rm = TRUE)
  x
}
own <- benchmark_imputation(recent, period, list("Seas-AR" = "Seas-AR", "last week" = last_week),
                            seed = 2, bandwidth = attr(tuned, "best"))
round(xtabs(nrmse ~ method + regime, aggregate(nrmse ~ method + regime, own, mean)), 3)
#>            regime
#> method      short medium  long
#>   Seas-AR   0.351  0.603 0.789
#>   last week 1.224  1.238 1.172
```

## Is the weekly deviation needed?

A model without it is a special case of the method:

``` r

bandwidth <- attr(tuned, "best")
variants <- list(
  "with weekly deviation"    = function(x) na_dsdi(x, period, bandwidth),
  "without weekly deviation" = function(x) na_dsdi(x, period, bandwidth, weekly = FALSE))
w <- benchmark_imputation(recent, period, variants, seed = 2)
round(xtabs(nrmse ~ method + regime, aggregate(nrmse ~ method + regime, w, mean)), 3)
#>                           regime
#> method                     short medium  long
#>   with weekly deviation    0.351  0.603 0.789
#>   without weekly deviation 0.344  0.632 0.842
```

At this roadside station the traffic on weekends differs from that on
working days, and the weekly deviation reduces the error in medium and
long gaps. That is not always so: at three stations in Surabaya the
model without it was slightly better
([`vignette("surabaya-imputation")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-imputation.md)).
A comparison like this one shows which model suits a series.

## Other data

- Half-hourly data have `period = c(48, 336)`, data every ten minutes
  `c(144, 1008)`. An `msts` object of the forecast package with two
  seasonal periods needs no `period`.
- The default works on a log scale and returns values of at least zero,
  which suits concentrations, traffic counts or electricity demand. For
  series that can be negative, such as temperatures, use
  `transform = "none"` and `lower = -Inf`.
- The series needs at least two weeks. The profiles in a long gap are
  only as good as the data around it: they are averages over neighboring
  days and weeks, weighted by the distance.
