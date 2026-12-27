# Tests of the day-ahead forecasts in Surabaya

Diebold-Mariano tests with the correction of Harvey, Leybourne and
Newbold that compare the forecasts in
[surabaya_forecasts](https://novrisuhermi.github.io/dsdi/reference/surabaya_forecasts.md)
obtained with the imputation of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) with
those obtained with each other imputation, for squared errors and a
horizon of 48 half-hours.

## Usage

``` r
surabaya_forecast_tests
```

## Format

A data frame with 140 rows and the columns `pollutant`, `model`,
`competitor`, `statistic` (negative values are in favor of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)) and
`p.value`.

## Examples

``` r
with(subset(surabaya_forecast_tests, p.value < 0.05),
     table(competitor, better = ifelse(statistic < 0, "Seas-AR", "competitor")))
#>           better
#> competitor Seas-AR competitor
#>     MEDIAN      13          6
#>     LI          11          5
#>     SEADEC      12          4
#>     KALMAN       8          2
```
