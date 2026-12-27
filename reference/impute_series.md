# Established imputation methods

Imputes a series with one of ten methods: the method of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) and
nine established methods for comparison. `imputation_methods()` lists
them.

## Usage

``` r
impute_series(x, method = "Seas-AR", period = NULL, lower = 0, ...)

imputation_methods()
```

## Arguments

- x:

  Numeric vector, `ts` or `msts` with missing values.

- method:

  One of the methods listed below.

- period:

  Number of observations per day and per week, as in
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md). Not
  needed for `"MEAN"`, `"MEDIAN"`, `"LI"` and `"KALMAN"`.

- lower:

  Lower limit of the imputed values, for example `-Inf` for series that
  can be negative.

- ...:

  For `"Seas-AR"`: further arguments of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

## Value

`impute_series()` returns the completed series in the form of `x`.
`imputation_methods()` returns a data frame with the names of the
methods and a description.

## Details

- `"Seas-AR"`: the method of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

- `"MEAN"`, `"MEDIAN"`: mean or median of the observed values.

- `"LI"`: linear interpolation, constant before the first and after the
  last observation.

- `"SS-MEAN"`, `"SS-MEDIAN"`, `"SS-LI"`: seasonal splitting. The values
  at the same time of the same day of the week form a series of their
  own, which is filled with its mean, its median or by linear
  interpolation. If a position of the week was never observed, the
  statistic of the whole series is used.

- `"SEADEC"`: seasonal decomposition. The gaps are interpolated, a
  constant daily profile is estimated by classical decomposition and
  removed, the adjusted series is interpolated and the profile is added
  back.
  [`imputeTS::na_seadec()`](https://SteffenMoritz.github.io/imputeTS/reference/na_seadec.html)
  works in the same way, with a robust STL decomposition.

- `"MSTL-LI"`: the same with the daily and weekly components of
  [`forecast::mstl()`](https://pkg.robjhyndman.com/forecast/reference/mstl.html).

- `"KALMAN"`: Kalman smoothing of an ARIMA(2,0,1) model, or of an AR(1)
  model if the estimation fails.

`"LI"` and the three `"SS"` methods give the same results as
`na_interpolation()` and `na_seasplit()` of the package 'imputeTS'.

## References

Bandara, K., Hyndman, R. J. and Bergmeir, C. (2025). MSTL: a
seasonal-trend decomposition algorithm for time series with multiple
seasonal patterns. *International Journal of Operational Research*,
52(1), 79-98.

Moritz, S. and Bartz-Beielstein, T. (2017). imputeTS: time series
missing value imputation in R. *The R Journal*, 9(1), 207-218.
[doi:10.32614/RJ-2017-009](https://doi.org/10.32614/RJ-2017-009)

## See also

[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md)

## Examples

``` r
imputation_methods()
#>       method                                               description
#> 1    Seas-AR        double-seasonal decomposition with an AR(1) bridge
#> 2       MEAN                                                      mean
#> 3     MEDIAN                                                    median
#> 4         LI                                      linear interpolation
#> 5    SS-MEAN                                  seasonal splitting, mean
#> 6  SS-MEDIAN                                seasonal splitting, median
#> 7      SS-LI                  seasonal splitting, linear interpolation
#> 8     SEADEC              interpolation after removing a daily profile
#> 9    MSTL-LI interpolation after removing the MSTL seasonal components
#> 10    KALMAN                 Kalman smoothing of an ARIMA(2,0,1) model
x <- marylebone$no2[1:2000]
y <- impute_series(x, "SEADEC", period = c(24, 168))
sum(is.na(x))
#> [1] 49
anyNA(y)
#> [1] FALSE
```
