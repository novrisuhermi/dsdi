# Rank tests for the comparison of imputation methods

`rank_methods()` ranks the methods in every scenario, that is, every set
of artificial gaps, and tests with the Friedman test whether all methods
are equally accurate. Two methods differ at the 5% level (Nemenyi test)
if their average ranks differ by more than the critical difference.
`paired_tests()` compares one method with each of the others by the
Wilcoxon signed-rank test and adjusts the p-values with Holm's method.

## Usage

``` r
rank_methods(x, value = "nrmse")

paired_tests(x, reference = "Seas-AR", value = "nrmse")
```

## Arguments

- x:

  Result of
  [`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md),
  or any data frame with a column `method`, the column `value` and
  columns that identify the scenario; or a matrix with one row per
  scenario and one column per method.

- value:

  Name of the column with the error.

- reference:

  Name of the method that is compared with the others.

## Value

`rank_methods()`: an object of class `dsdi_ranks`, a list with the
average `ranks` (1 is best), the `statistic`, degrees of freedom `df`
and `p.value` of the Friedman test, the numbers `n` of scenarios and `k`
of methods, and the `critical_difference`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
shows the ranks.

`paired_tests()`: a data frame with one row per competitor: the
`median_difference` of the errors (negative values are in favor of
`reference`), `wins`, the percentage of the scenarios in which
`reference` has the smaller error, and the p-values, raw and adjusted.

## Details

The tests assume that the scenarios are independent. Several sets of
gaps in the same series are not. If there are several series, compare
the methods also on the mean errors of the series, with one row per
series (see the examples).

## References

Demsar, J. (2006). Statistical comparisons of classifiers over multiple
data sets. *Journal of Machine Learning Research*, 7, 1-30.

## Examples

``` r
methods <- subset(surabaya_accuracy, kind == "method")
rank_methods(methods)
#> Average ranks of 10 methods in 270 scenarios (1 is best)
#>   Seas-AR    SEADEC   MSTL-LI    KALMAN        LI   SS-MEAN     SS-LI SS-MEDIAN 
#>      2.14      2.89      3.52      3.69      5.13      6.40      6.73      7.27 
#>      MEAN    MEDIAN 
#>      8.11      9.13 
#> 
#> Friedman test: chi-squared = 1497.8, df = 9, p-value < 2.2e-16
#> Critical difference of the ranks (Nemenyi, 5% level): 0.82
paired_tests(methods)
#>   competitor median_difference     wins      p.value   p.adjusted
#> 1       MEAN       -0.45666825 97.77778 1.015472e-45 7.108301e-45
#> 2     MEDIAN       -0.49429348 98.88889 8.314005e-46 6.651204e-45
#> 3         LI       -0.11268752 76.29630 4.900429e-27 1.960172e-26
#> 4    SS-MEAN       -0.36780992 98.14815 1.061593e-45 7.108301e-45
#> 5  SS-MEDIAN       -0.40524290 98.51852 1.097546e-45 7.108301e-45
#> 6      SS-LI       -0.36433948 99.62963 4.982595e-46 4.484335e-45
#> 7     SEADEC       -0.05297341 68.88889 1.023557e-19 1.023557e-19
#> 8    MSTL-LI       -0.04809975 74.81481 2.073034e-22 6.219101e-22
#> 9     KALMAN       -0.07766786 72.59259 3.304261e-22 6.608523e-22

# one row per series
by_series <- aggregate(nrmse ~ station + pollutant + method, methods, mean)
paired_tests(by_series)
#>   competitor median_difference      wins      p.value   p.adjusted
#> 1       MEAN       -0.47525529 100.00000 6.103516e-05 0.0005493164
#> 2     MEDIAN       -0.50086370 100.00000 6.103516e-05 0.0005493164
#> 3         LI       -0.16349410  93.33333 1.220703e-04 0.0005493164
#> 4    SS-MEAN       -0.39812760 100.00000 6.103516e-05 0.0005493164
#> 5  SS-MEDIAN       -0.41375380 100.00000 6.103516e-05 0.0005493164
#> 6      SS-LI       -0.36487324 100.00000 6.103516e-05 0.0005493164
#> 7     SEADEC       -0.06690502  93.33333 1.831055e-04 0.0005493164
#> 8    MSTL-LI       -0.08424812  93.33333 3.051758e-04 0.0006103516
#> 9     KALMAN       -0.13003066  86.66667 3.051758e-04 0.0006103516
```
