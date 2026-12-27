# Select the bandwidths

Tries pairs of bandwidths for
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) on
artificial gaps and returns the mean error of every pair. To judge the
method fairly, use other series than the one that will be imputed, such
as the records of other stations or of an earlier year. With several
series the errors are normalized by the standard deviation of each
series and averaged.

## Usage

``` r
tune_bandwidth(
  series,
  period = NULL,
  day = c(3.5, 7, 14, 28),
  week = c(2, 4, 8, 16),
  regimes = gap_regimes(period),
  rate = 0.2,
  reps = 2,
  seed = NULL,
  gaps = NULL,
  ...
)
```

## Arguments

- series:

  Numeric vector, or a data frame, matrix or list of series.

- period:

  Number of observations per day and per week, as in
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

- day, week:

  Bandwidths to try for the daily profile (in days) and for the weekly
  deviation (in weeks).

- regimes:

  Named list with the shortest and longest gap of every regime, see
  [`gap_regimes()`](https://novrisuhermi.github.io/dsdi/reference/sample_gaps.md).

- rate:

  Share of the observed values to remove.

- reps:

  Number of random sets of gaps for each regime and rate.

- seed:

  Optional seed for the gaps.

- gaps:

  Optional data frame with the gaps to use instead of random ones, with
  the columns `series`, `regime`, `rate`, `rep`, `start` and `length`,
  where `series` has the names of the series.

- ...:

  Further arguments of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md),
  such as `transform`.

## Value

An object of class `dsdi_tuning`, a data frame with the columns `day`,
`week` and `nrmse`. The attribute `best` has the pair with the smallest
error, in the form of the argument `bandwidth` of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md), and
the attribute `errors` the errors in every set of gaps.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
shows the errors as a heat map.

## Examples

``` r
past <- marylebone$no2[marylebone$time < as.POSIXct("2003-01-01", tz = "UTC")]
# \donttest{
tuned <- tune_bandwidth(past, c(24, 168), day = c(7, 14, 28), week = c(4, 8, 16),
                        seed = 1)
tuned
#> Mean normalized error of the imputation by bandwidth
#> (rows: daily profile, in days; columns: weekly deviation, in weeks)
#> 
#>     week
#> day       4      8     16
#>   7  0.6643 0.6465 0.6371
#>   14 0.6576 0.6403 0.6310
#>   28 0.6574 0.6405 0.6313
#> 
#> Smallest error: bandwidth = c(14, 16)
attr(tuned, "best")
#> [1] 14 16
# }
```
