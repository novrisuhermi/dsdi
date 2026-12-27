# Plot an imputation

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
returns a ggplot2 plot,
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws it. With
`type = "series"` the plot shows the observed values with the imputed
values in red and their limits (see
[augment()](https://novrisuhermi.github.io/dsdi/reference/dsdi-methods.md))
as a band. With `type = "components"` it shows the transformed series
and its components; the imputed parts of the series and of the remainder
are red.

## Usage

``` r
# S3 method for class 'dsdi'
autoplot(
  object,
  type = c("series", "components"),
  range = NULL,
  level = 95,
  ...
)

# S3 method for class 'dsdi'
plot(x, ...)
```

## Arguments

- object, x:

  Result of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

- type:

  `"series"` or `"components"`.

- range:

  First and last time to show, on the scale of the argument `time` of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) or,
  without it, as positions in the series.

- level:

  Coverage of the band, in percent.

- ...:

  [`plot()`](https://rdrr.io/r/graphics/plot.default.html): arguments
  passed to
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html).
  Otherwise not used.

## Value

A `ggplot` object;
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) returns it
invisibly.

## Examples

``` r
utc <- function(x) as.POSIXct(x, tz = "UTC")
no2 <- marylebone[marylebone$time >= utc("2003-01-01"), ]
fit <- dsdi(no2$no2, period = c(24, 168), time = no2$time)
autoplot(fit, range = utc(c("2003-07-07", "2003-08-25")))

autoplot(fit, type = "components", range = utc(c("2003-07-07", "2003-08-25")))
```
