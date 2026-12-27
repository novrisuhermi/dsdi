# Plot the results of a comparison

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
methods for the results of
[`tune_bandwidth()`](https://novrisuhermi.github.io/dsdi/reference/tune_bandwidth.md)
(a heat map of the errors, the smallest in bold) and
[`rank_methods()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md)
(the average ranks; methods inside the shaded band do not differ from
the best one at the 5% level).

## Usage

``` r
# S3 method for class 'dsdi_tuning'
autoplot(object, ...)

# S3 method for class 'dsdi_ranks'
autoplot(object, ...)
```

## Arguments

- object:

  Result of
  [`tune_bandwidth()`](https://novrisuhermi.github.io/dsdi/reference/tune_bandwidth.md)
  or
  [`rank_methods()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md).

- ...:

  Not used.

## Value

A `ggplot` object.

## Examples

``` r
autoplot(rank_methods(subset(surabaya_accuracy, kind == "method")))
```
