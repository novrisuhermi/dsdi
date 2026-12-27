# Accuracy of imputation methods in Surabaya

Results of a comparison of ten imputation methods on artificial gaps in
the half-hourly records of five pollutants at three air quality
monitoring stations in Surabaya, Indonesia, from 1 January to 20
December 2018. In every series, 10% or 30% of the observed values were
removed in short gaps (up to two hours), medium gaps (up to one day) or
long gaps (up to one week), three times each: 270 scenarios in all.
[`vignette("surabaya-imputation")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-imputation.md)
presents the comparison.

## Usage

``` r
surabaya_accuracy
```

## Format

A data frame with 4,320 rows and twelve columns:

- station:

  SUF 1 (Taman Prestasi), SUF 6 (Wonorejo) or SUF 7 (Kebonsari)

- pollutant:

  PM10, NO2, SO2, CO or O3

- regime, rate, rep:

  length of the gaps, share of the observed values that was removed, and
  repetition

- kind:

  `"method"` for the ten methods of
  [`impute_series()`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md),
  `"variant"` for five variants of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) and
  `"check"` for
  [`imputeTS::na_seadec()`](https://SteffenMoritz.github.io/imputeTS/reference/na_seadec.html)

- method:

  name of the method or variant

- n:

  number of removed values

- rmse, mae:

  errors, in mg/m3 for CO and in ug/m3 for the other pollutants

- nrmse:

  RMSE divided by the standard deviation of the series

- seconds:

  computing time on one processor core

## Details

The records themselves are not part of the package. The scripts that
produced the results are in the folder `data-raw/surabaya` of the
repository.

## See also

[surabaya_gaps](https://novrisuhermi.github.io/dsdi/reference/surabaya_gaps.md)
for the gaps,
[surabaya_bandwidth](https://novrisuhermi.github.io/dsdi/reference/surabaya_bandwidth.md)
for the selection of the bandwidths

## Examples

``` r
methods <- subset(surabaya_accuracy, kind == "method")
round(xtabs(nrmse ~ method + regime, aggregate(nrmse ~ method + regime, methods, mean),
            drop.unused.levels = TRUE), 3)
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
