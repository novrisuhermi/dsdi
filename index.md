# dsdi

**dsdi** fills gaps in time series with a daily and a weekly cycle, such
as hourly or half-hourly records of air quality, traffic or electricity
demand. It is made for gaps of several hours to several weeks, where
linear interpolation draws a straight line and a seasonal mean misses
the level of the week.

The name stands for double-seasonal decomposition imputation. The method
splits the series into a trend, a daily profile, a weekly deviation and
a remainder, using only the observed values, and imputes the parts
separately.

## Installation

``` r

# install.packages("pak")
pak::pak("novrisuhermi/dsdi")
```

dsdi needs R 4.2 or later and builds on the
[forecast](https://pkg.robjhyndman.com/forecast/) and
[ggplot2](https://ggplot2.tidyverse.org) packages.

## Example

`marylebone` has two years of hourly NO2 concentrations from a roadside
station in London. In the summer of 2003 the record has a gap of 444
hours. [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
needs the series, with `NA` for the missing hours, and the number of
observations per day and per week:

``` r

library(dsdi)
fit <- dsdi(marylebone$no2, period = c(24, 168), time = marylebone$time)
fit
#> Double-seasonal decomposition imputation
#> Series:     17520 values, 24 per day and 168 per week
#> Missing:    684 values (3.9%) in 70 gaps, the longest of 444 values
#> Bandwidths: 14 days for the daily profile, 16 weeks for the weekly deviation
#> Transform:  log(1 + x / 45)
#> Remainder:  AR(1) with coefficient 0.839
```

``` r

library(ggplot2)
summer <- as.POSIXct(c("2003-07-07", "2003-08-25"), tz = "UTC")
autoplot(fit, range = summer) + labs(y = "NO2 (ppb)")
```

![NO2 at Marylebone Road in July and August 2003. A gap of 18 days is
filled with values that follow the daily and weekly cycle, with a 95%
band.](https://raw.githubusercontent.com/novrisuhermi/dsdi/main/man/figures/README-gap-1.png)

[`na_dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
returns only the completed series:

``` r

completed <- na_dsdi(marylebone$no2, period = c(24, 168))
anyNA(completed)
#> [1] FALSE
```

## How it works

1.  **Transform.** The series is divided by its median and transformed
    to `log(1 + x)`, because the daily cycle is stronger when the level
    is high.
2.  **Decompose.** The trend is a moving average over one week. The
    daily and the weekly profile are averages over the neighboring days
    and weeks, with Gaussian weights, so they can change over the year.
    All averages skip the missing values, and nothing has to be filled
    beforehand.
3.  **Bridge the remainder.** What is left is modeled as an
    autoregressive process. In a gap it leads from the last to the next
    observation and returns to zero in between if the gap is long. The
    formula gives the same values as the Kalman smoother.
4.  **Add up** and transform back.

A short gap is therefore filled from the neighboring values, and a long
one from the daily and weekly profile at the level of the surrounding
weeks.

``` r

autoplot(fit, type = "components", range = summer)
```

![The log series and its trend, daily profile, weekly deviation and
remainder in July and August
2003.](https://raw.githubusercontent.com/novrisuhermi/dsdi/main/man/figures/README-components-1.png)

## How accurate is it?

`surabaya_accuracy` has the results of a comparison on 15 half-hourly
air quality series from Surabaya, Indonesia. Values were removed in
short gaps (up to two hours), medium gaps (up to a day) and long gaps
(up to a week), and imputed by ten methods. The table shows the root
mean squared error divided by the standard deviation of the series;
Seas-AR is the method of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

``` r

methods <- subset(surabaya_accuracy, kind == "method")
means <- aggregate(nrmse ~ method + regime, methods, mean)
round(xtabs(nrmse ~ method + regime, means, drop.unused.levels = TRUE), 3)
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

In short gaps the methods that use the neighboring values are almost
equally good, and a simple seasonal decomposition (SEADEC) is slightly
better than
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md). In
longer gaps
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) has
the smallest errors. A better imputation does not always give a better
forecast, though: see the article [Does the imputation matter for
forecasts?](https://novrisuhermi.github.io/dsdi/articles/surabaya-forecasts.html)

[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md)
makes the same kind of comparison with your own data.

## Functions

- [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md),
  [`na_dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md):
  decomposition and imputation
- [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html),
  [`augment()`](https://generics.r-lib.org/reference/augment.html),
  [`glance()`](https://generics.r-lib.org/reference/glance.html),
  [`summary()`](https://rdrr.io/r/base/summary.html): graphics and
  tables of the result
- [`tune_bandwidth()`](https://novrisuhermi.github.io/dsdi/reference/tune_bandwidth.md):
  selection of the two bandwidths
- [`impute_series()`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md):
  nine other methods, such as interpolation, seasonal splitting,
  seasonal decomposition and Kalman smoothing
- [`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md),
  [`rank_methods()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md),
  [`paired_tests()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md):
  comparison of methods on artificial gaps, with tests
- [`gap_summary()`](https://novrisuhermi.github.io/dsdi/reference/gap_summary.md),
  [`sample_gaps()`](https://novrisuhermi.github.io/dsdi/reference/sample_gaps.md):
  description of real gaps, and artificial gaps
- [`ar1_bridge()`](https://novrisuhermi.github.io/dsdi/reference/ar1_bridge.md):
  imputation of an autoregressive process in closed form

## Learn more

- [Get started](https://novrisuhermi.github.io/dsdi/articles/dsdi.html):
  a complete example, with a check of the accuracy and the choice of the
  bandwidths
- [How the method
  works](https://novrisuhermi.github.io/dsdi/articles/method.html): the
  equations, checked step by step
- [Imputing air quality data in
  Surabaya](https://novrisuhermi.github.io/dsdi/articles/surabaya-imputation.html):
  gaps, cycles, and a comparison of ten methods and five variants
- [Does the imputation matter for
  forecasts?](https://novrisuhermi.github.io/dsdi/articles/surabaya-forecasts.html):
  day-ahead forecasts with seven models and five imputations

They are also vignettes of the package, if it is installed with
`remotes::install_github("novrisuhermi/dsdi", build_vignettes = TRUE)`.
The scripts in
[`data-raw/surabaya`](https://github.com/novrisuhermi/dsdi/tree/main/data-raw/surabaya)
repeat the comparisons. The measurements from Surabaya are not part of
the package.

## Citation

``` R
Suhermi N, Choiruddin A, Firdhani Z, Amalia R (2026). _dsdi:
Double-Seasonal Decomposition Imputation of Time Series_. R package
version 0.1.0, <https://github.com/novrisuhermi/dsdi>.
```

## Code of Conduct

Please note that the dsdi project is released with a [Contributor Code
of Conduct](https://novrisuhermi.github.io/dsdi/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.

## License

This package is free and open source software, licensed under GPL (\>=
3).
