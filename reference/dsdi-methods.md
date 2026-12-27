# Results of an imputation as data frames

[`augment()`](https://generics.r-lib.org/reference/augment.html) returns
the observed and imputed values with the components of the
decomposition,
[`glance()`](https://generics.r-lib.org/reference/glance.html) one row
with the characteristics of the fit.

## Usage

``` r
# S3 method for class 'dsdi'
augment(x, level = 95, ...)

# S3 method for class 'dsdi'
glance(x, ...)

# S3 method for class 'dsdi'
summary(object, ...)
```

## Arguments

- x, object:

  Result of
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md).

- level:

  Coverage of the limits, in percent.

- ...:

  Not used.

## Value

[`augment()`](https://generics.r-lib.org/reference/augment.html): a data
frame with the columns `time`, `observed`, `imputed` (the completed
series), `missing`, `lower`, `upper`, `trend`, `daily`, `weekly` and
`remainder`. The components are on the transformed scale; `lower` and
`upper` are `NA` where the series is observed.

[`glance()`](https://generics.r-lib.org/reference/glance.html): a data
frame with one row.

[`summary()`](https://rdrr.io/r/base/summary.html): an object that
prints the fit with the standard deviations of the components.

## Details

The limits `lower` and `upper` of the imputed values come from the
conditional variance of the remainder in
[`ar1_bridge()`](https://novrisuhermi.github.io/dsdi/reference/ar1_bridge.md)
and the normal distribution, transformed back to the scale of the
series. They do not account for the uncertainty of the other components,
and they hold for single values, not for a whole gap.

## Examples

``` r
no2 <- marylebone[marylebone$time >= as.POSIXct("2003-01-01", tz = "UTC"), ]
fit <- dsdi(no2$no2, period = c(24, 168), time = no2$time)
a <- augment(fit)
head(a[a$missing, c("time", "imputed", "lower", "upper")])
#>                    time  imputed     lower    upper
#> 3   2003-01-01 02:00:00 27.44267 17.928585 38.25119
#> 155 2003-01-07 10:00:00 67.60152 50.416687 87.66985
#> 156 2003-01-07 11:00:00 63.25447 44.416441 85.77312
#> 157 2003-01-07 12:00:00 64.59594 47.842966 84.15996
#> 349 2003-01-15 12:00:00 67.40191 53.102286 83.64706
#> 683 2003-01-29 10:00:00 19.12057  9.412501 30.36328
glance(fit)
#>      n missing gaps longest bandwidth_day bandwidth_week       phi scale
#> 1 8760     549   37     444            14             16 0.8618587    52
summary(fit)
#> Double-seasonal decomposition imputation
#> Series:     8760 values, 24 per day and 168 per week
#> Missing:    549 values (6.3%) in 37 gaps, the longest of 444 values
#> Bandwidths: 14 days for the daily profile, 16 weeks for the weekly deviation
#> Transform:  log(1 + x / 52)
#> Remainder:  AR(1) with coefficient 0.862
#> 
#> Standard deviations of the components at the observed values (log scale) 
#>     trend     daily    weekly remainder 
#>     0.105     0.104     0.070     0.170 
```
