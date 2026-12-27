# Describe the gaps of a series

Describe the gaps of a series

## Usage

``` r
gap_summary(x, period = NULL)
```

## Arguments

- x:

  Numeric vector or `ts`, or a data frame, matrix or list of several
  series.

- period:

  Number of observations per day and per week, as in
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md), or
  only the number per day. If it is given, the share of missing values
  in gaps longer than a day is computed.

## Value

A data frame with one row per series: `series`, the length `n`, the
number and the percentage of `missing` values, the number of `gaps`,
their `median` and `longest` length, and `percent_long`, the percentage
of the missing values that lie in gaps longer than a day.

## Examples

``` r
gap_summary(marylebone[c("no2", "o3")], period = c(24, 168))
#>   series     n missing  percent gaps median longest percent_long
#> 1    no2 17520     684 3.904110   70      2     444     82.01754
#> 2     o3 17520     585 3.339041  217      1     173     53.33333
```
