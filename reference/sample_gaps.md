# Artificial gaps

`sample_gaps()` draws the positions of gaps in the observed stretches of
a series, so that imputation methods can be tested on values that are
known. The lengths are drawn uniformly from a range. A gap is accepted
only if all its values and one more value on each side are observed and
not yet used, so gaps never touch each other or a real gap.
`gap_index()` turns the positions into the indices of the removed
values, and `gap_regimes()` gives the ranges for short, medium and long
gaps: up to two hours, up to one day and up to one week.

## Usage

``` r
sample_gaps(x, rate = 0.1, length = c(1, 1), seed = NULL)

gap_index(gaps)

gap_regimes(period)
```

## Arguments

- x:

  Numeric vector or `ts`.

- rate:

  Share of the observed values to remove.

- length:

  Shortest and longest gap, in numbers of values.

- seed:

  Optional seed. The state of the random number generator is restored
  afterwards.

- gaps:

  Data frame with the columns `start` and `length`.

- period:

  Number of observations per day and per week, as in
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

## Value

`sample_gaps()`: a data frame with the columns `start` and `length`.
`gap_index()`: an integer vector. `gap_regimes()`: a named list of
ranges.

## See also

[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md),
which uses these functions.

## Examples

``` r
gap_regimes(c(24, 168))
#> $short
#> [1] 1 2
#> 
#> $medium
#> [1]  3 24
#> 
#> $long
#> [1]  25 168
#> 
g <- sample_gaps(marylebone$no2, rate = 0.1, length = c(3, 24), seed = 1)
head(g)
#>   start length
#> 1    30      5
#> 2   128     22
#> 3   220     17
#> 4   456      7
#> 5   502     12
#> 6   534     11
masked <- marylebone$no2
masked[gap_index(g)] <- NA
mean(is.na(masked))
#> [1] 0.1360731
```
