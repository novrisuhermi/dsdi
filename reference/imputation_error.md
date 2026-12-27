# Error of imputed values

Error of imputed values

## Usage

``` r
imputation_error(truth, estimate, index)
```

## Arguments

- truth:

  The series before values were removed.

- estimate:

  The completed series.

- index:

  Indices of the removed values, see
  [`gap_index()`](https://novrisuhermi.github.io/dsdi/reference/sample_gaps.md).

## Value

A data frame with one row: `rmse`, `mae` and `nrmse`, the RMSE divided
by the standard deviation of the observed values of `truth`.

## Examples

``` r
x <- marylebone$no2[1:2000]
i <- gap_index(sample_gaps(x, rate = 0.1, length = c(3, 24), seed = 1))
masked <- x
masked[i] <- NA
imputation_error(x, na_dsdi(masked, period = c(24, 168)), i)
#>       rmse      mae     nrmse
#> 1 10.02547 7.114809 0.7449191
```
