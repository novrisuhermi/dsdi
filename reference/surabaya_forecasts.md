# Accuracy of day-ahead forecasts in Surabaya

Errors of day-ahead forecasts of five pollutants at the station SUF 1
(see
[surabaya_accuracy](https://novrisuhermi.github.io/dsdi/reference/surabaya_accuracy.md))
for the 20 days from 1 to 20 December 2018. Seven forecasting models
were trained on the preceding months, with the missing values imputed by
five methods. At every forecast origin the imputation used only the
values up to that time.
[`vignette("surabaya-forecasts")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-forecasts.md)
describes the models and the results.

## Usage

``` r
surabaya_forecasts
```

## Format

A data frame with 175 rows and seven columns:

- pollutant:

  PM10, NO2, SO2, CO or O3

- model:

  Seasonal naive, TSR (time series regression), LightGBM, MLP, LSTM, TCN
  or TSR-LSTM

- imputation:

  MEDIAN, LI, SEADEC, KALMAN or Seas-AR, see
  [`impute_series()`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md)

- n:

  number of observed values in the test period

- rmse, mae:

  errors, in mg/m3 for CO and in ug/m3 for the other pollutants

- seed_sd:

  standard deviation of the RMSE between two random seeds of the neural
  networks, `NA` for the other models

## See also

[surabaya_forecast_tests](https://novrisuhermi.github.io/dsdi/reference/surabaya_forecast_tests.md)

## Examples

``` r
no2 <- subset(surabaya_forecasts, pollutant == "NO2")
round(xtabs(rmse ~ model + imputation, no2), 2)
#>                 imputation
#> model            MEDIAN    LI SEADEC KALMAN Seas-AR
#>   Seasonal naive  10.70  8.24  11.71  12.41    6.35
#>   TSR             12.33  9.72  10.95  13.30    9.61
#>   LightGBM         6.08  5.24   6.02   6.44    4.95
#>   MLP              5.23  4.84   5.12   5.40    4.56
#>   LSTM             7.39  6.43   7.71   6.68    4.91
#>   TCN              5.82  5.63   8.86   6.38    4.78
#>   TSR-LSTM         6.25  6.05   8.11   6.20    5.61
```
