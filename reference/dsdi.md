# Double-seasonal decomposition imputation

Decomposes a series with a daily and a weekly cycle into a trend, a
daily profile, a weekly deviation and a remainder, and imputes its
missing values. The method is called Seas-AR, a seasonal decomposition
with an autoregressive bridge. `dsdi()` returns the decomposition and
the imputation; `na_dsdi()` returns only the completed series.

## Usage

``` r
dsdi(
  x,
  period = NULL,
  bandwidth = c(14, 16),
  weekly = TRUE,
  transform = c("log", "none"),
  remainder = c("ar1", "linear", "none"),
  passes = 3,
  lower = 0,
  time = NULL
)

na_dsdi(x, ...)
```

## Arguments

- x:

  Numeric vector, `ts` or
  [msts](https://pkg.robjhyndman.com/forecast/reference/msts.html)
  object with missing values.

- period:

  Number of observations per day and per week, for example `c(24, 168)`
  for hourly and `c(48, 336)` for half-hourly data. Other pairs of
  nested cycles are possible, as long as the second period is a multiple
  of the first. Not needed for an `msts` object with two seasonal
  periods.

- bandwidth:

  Bandwidths of the kernels: the first for the daily profile, in days,
  the second for the weekly deviation, in weeks. `Inf` gives a profile
  that is the same over the whole series.
  [`tune_bandwidth()`](https://novrisuhermi.github.io/dsdi/reference/tune_bandwidth.md)
  selects the bandwidths from data.

- weekly:

  If `FALSE`, the model has no weekly deviation.

- transform:

  `"log"` (default), or `"none"` for a decomposition on the original
  scale.

- remainder:

  Imputation of the remainder: `"ar1"` (default) for
  [`ar1_bridge()`](https://novrisuhermi.github.io/dsdi/reference/ar1_bridge.md),
  `"linear"` for linear interpolation, or `"none"` to leave it out, so
  that the imputed values are the sum of the other components.

- passes:

  Number of times the components are updated.

- lower:

  Lower limit of the imputed values. Use `-Inf` together with
  `transform = "none"` for a series that can be negative.

- time:

  Optional vector of time stamps, used by
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  and [`augment()`](https://generics.r-lib.org/reference/augment.html).

- ...:

  For `na_dsdi()`: arguments passed to `dsdi()`.

## Value

`dsdi()` returns an object of class `dsdi`, a list with

- imputed:

  the completed series, with the attributes of `x`

- x, time:

  the series as a numeric vector, and the time stamps

- transformed:

  the transformed series

- trend, daily, weekly, remainder:

  the components on the transformed scale, the remainder with its
  missing values imputed

- variance:

  conditional variance of the imputed remainder, 0 at observed values
  and `NA` if `remainder` is not `"ar1"`

- phi, scale:

  the autoregressive coefficient of the remainder and the scale `m` of
  the transform

- period, bandwidth, settings:

  the arguments used

Use
[augment()](https://novrisuhermi.github.io/dsdi/reference/dsdi-methods.md)
for a data frame of the results,
[autoplot()](https://novrisuhermi.github.io/dsdi/reference/autoplot.dsdi.md)
for graphics and [`summary()`](https://rdrr.io/r/base/summary.html) for
an overview. `na_dsdi()` returns the completed series in the form of
`x`.

## Details

The series is imputed in four steps, which
[`vignette("method")`](https://novrisuhermi.github.io/dsdi/articles/method.md)
explains in detail:

1.  The series is transformed to `log(1 + x / m)`, where `m` is the
    median of the observed values.

2.  The transformed series is split into a trend (a centered moving
    average over one week), a daily profile and a deviation of every day
    of the week from that profile. The profiles are smoothed across days
    and weeks with Gaussian kernels, so they may change over the year.
    Only observed values enter the averages. The components are updated
    in turn, `passes` times.

3.  The missing values of the remainder are imputed with
    [`ar1_bridge()`](https://novrisuhermi.github.io/dsdi/reference/ar1_bridge.md).

4.  The sum of the components is transformed back.

In a short gap the imputed values follow the neighboring observations.
In a long gap the remainder fades out and the imputed values follow the
trend and the daily and weekly profiles of the surrounding weeks.

Cycles are counted from the first value of the series, which need not be
at midnight or on a Monday. The time stamps must be regular: missing
times have to be present with the value `NA`.

## See also

[`impute_series()`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md)
for other imputation methods,
[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md)
to compare them.

## Examples

``` r
no2 <- marylebone$no2[marylebone$time >= as.POSIXct("2003-01-01", tz = "UTC")]
fit <- dsdi(no2, period = c(24, 168))
fit
#> Double-seasonal decomposition imputation
#> Series:     8760 values, 24 per day and 168 per week
#> Missing:    549 values (6.3%) in 37 gaps, the longest of 444 values
#> Bandwidths: 14 days for the daily profile, 16 weeks for the weekly deviation
#> Transform:  log(1 + x / 52)
#> Remainder:  AR(1) with coefficient 0.862

completed <- na_dsdi(no2, period = c(24, 168))
anyNA(completed)
#> [1] FALSE
```
