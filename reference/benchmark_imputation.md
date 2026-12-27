# Compare imputation methods on artificial gaps

Removes values from a series, imputes them with several methods and
measures the errors. All methods get the same gaps.

## Usage

``` r
benchmark_imputation(
  x,
  period = NULL,
  methods = imputation_methods()$method,
  regimes = gap_regimes(period),
  rates = c(0.1, 0.3),
  reps = 3,
  seed = NULL,
  gaps = NULL,
  ...
)
```

## Arguments

- x:

  Numeric vector, `ts` or `msts`. Its own missing values are never used
  to measure an error.

- period:

  Number of observations per day and per week, as in
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

- methods:

  Names of methods from
  [`imputation_methods()`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md),
  or a named list whose elements are such names or functions that take a
  series with missing values and return it completed.

- regimes:

  Named list with the shortest and longest gap of every regime, see
  [`gap_regimes()`](https://novrisuhermi.github.io/dsdi/reference/sample_gaps.md).

- rates:

  Shares of the observed values to remove.

- reps:

  Number of random sets of gaps for each regime and rate.

- seed:

  Optional seed for the gaps.

- gaps:

  Optional data frame with the gaps to use instead of random ones, with
  the columns `regime`, `rate`, `rep`, `start` and `length`.

- ...:

  Arguments of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) for
  the method `"Seas-AR"`, for example `bandwidth`.

## Value

A data frame with one row for every regime, rate, repetition and method:
the number `n` of removed values, the root mean squared error `rmse`,
the mean absolute error `mae`, the normalized error `nrmse` (the RMSE
divided by the standard deviation of the observed series) and the
computing time in `seconds`.

## See also

[`rank_methods()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md)
and
[`paired_tests()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md)
for tests of the differences.

## Examples

``` r
no2 <- marylebone$no2[marylebone$time < as.POSIXct("2002-07-01", tz = "UTC")]
b <- benchmark_imputation(no2, c(24, 168), methods = c("Seas-AR", "LI", "SEADEC"),
                          rates = 0.1, reps = 2, seed = 1)
aggregate(nrmse ~ method + regime, b, mean)
#>    method regime     nrmse
#> 1 Seas-AR  short 0.4475456
#> 2      LI  short 0.4564065
#> 3  SEADEC  short 0.4506328
#> 4 Seas-AR medium 0.6510438
#> 5      LI medium 0.8268711
#> 6  SEADEC medium 0.6780965
#> 7 Seas-AR   long 0.8389307
#> 8      LI   long 1.1142992
#> 9  SEADEC   long 0.9063197
```
