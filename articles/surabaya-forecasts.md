# Case study: does the imputation matter for forecasts?

[`vignette("surabaya-imputation")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-imputation.md)
compares imputation methods by how well they restore removed values.
Often the completed series is only an intermediate result, for example
the training data of a forecasting model. This case study asks whether a
better imputation also gives better day-ahead forecasts. The answer
depends on where the gaps are.

``` r

library(dsdi)
library(ggplot2)
theme_set(theme_minimal() + theme(panel.grid.minor = element_blank()))
```

## Design

The five pollutants at the station SUF 1 are forecast for the 20 days
from 1 to 20 December 2018. Every midnight, the models predict the 48
half-hourly values of the next day. The history is imputed with five
methods: the median, linear interpolation (LI), SEADEC, the Kalman
smoother and
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
(Seas-AR).

An imputation can carry information from the test period into the past,
for example when the median is computed from the whole year. To avoid
this,

1.  the history for training is imputed from the values before 1
    December only,
2.  at every forecast origin the imputation is repeated with the values
    up to that time, as it would be in operation,
3.  forecasts are compared with measured values only, never with imputed
    ones.

With the package, the second rule is one line. For a series `x` and the
20 origins,

``` r

origins <- 334 * 48 + 48 * 0:19
histories <- lapply(origins, function(o) na_dsdi(x[seq_len(o)], period = c(48, 336)))
```

## Models

| Model | Description |
|----|----|
| Seasonal naive | the values of the same time one week earlier |
| TSR | time series regression with a linear trend and dummies for the 48 half-hours and the 7 weekdays |
| LightGBM | one model for all horizons with 14 features: horizon, time and weekday of the target, five recent values, the values 1, 2, 7 and 14 days before the target, and the means of the last day and week; learning rate 0.03, 31 leaves, early stopping |
| MLP | dense layers with 128 and 64 units |
| LSTM | one layer with 64 units, followed by a dense layer with 64 units |
| TCN | five causal convolutions with 32 filters and dilations 1 to 16, followed by a dense layer with 64 units |
| TSR-LSTM | the TSR plus an LSTM for its residuals |

The regression is

y_t=\beta_0+\beta_1t+\sum\_{i=2}^{48}\alpha_iH\_{i,t}+\sum\_{j=2}^{7}\gamma_jE\_{j,t}+e_t

with half-hour dummies H and weekday dummies E. The neural networks get
the last 48 values as a sequence, together with the 48 values one week
before the forecast period and the time of day and day of the week of
the origin. They are trained on 2,313 origins from 15 January to 31
October with the Adam optimizer (learning rate 0.002, batches of 256, at
most 20 epochs). November is used for early stopping. Every network is
trained with two random seeds and the two forecasts are averaged.

The code is in
[`data-raw/surabaya/3-forecasts.R`](https://github.com/novrisuhermi/dsdi/blob/main/data-raw/surabaya/3-forecasts.R).
The results were computed with R 4.3.3, lightgbm 4.7.0 and keras3 1.5.1
with Keras 3.15.1 and TensorFlow 2.21, and with these versions the
script reproduces them exactly. With another version of Keras the errors
of the neural networks change by a few percent.

## Errors

RMSE of the forecasts, in mg/m3 for CO and in ug/m3 for the other
pollutants:

``` r

for (p in levels(surabaya_forecasts$pollutant)) {
  cat("\n", p, "\n", sep = "")
  print(with(subset(surabaya_forecasts, pollutant == p),
             signif(tapply(rmse, list(model, imputation), sum), 3)))
}
#>
#> PM10
#>                MEDIAN   LI SEADEC KALMAN Seas-AR
#> Seasonal naive   47.4 47.4   47.4   47.4    47.4
#> TSR              50.9 52.6   52.5   49.4    51.7
#> LightGBM         35.1 35.5   36.9   36.7    37.9
#> MLP              33.2 34.2   34.4   34.6    34.4
#> LSTM             31.5 33.2   33.3   34.3    35.4
#> TCN              33.1 33.5   33.8   33.3    34.7
#> TSR-LSTM         44.4 39.2   40.6   34.3    43.3
#>
#> NO2
#>                MEDIAN   LI SEADEC KALMAN Seas-AR
#> Seasonal naive  10.70 8.24  11.70  12.40    6.35
#> TSR             12.30 9.72  10.90  13.30    9.61
#> LightGBM         6.08 5.24   6.02   6.44    4.95
#> MLP              5.23 4.84   5.12   5.40    4.56
#> LSTM             7.39 6.43   7.71   6.68    4.91
#> TCN              5.82 5.63   8.86   6.38    4.78
#> TSR-LSTM         6.25 6.05   8.11   6.20    5.61
#>
#> SO2
#>                MEDIAN   LI SEADEC KALMAN Seas-AR
#> Seasonal naive   23.9 23.8   23.8   23.7    23.6
#> TSR              33.8 35.9   36.0   35.4    35.3
#> LightGBM         20.0 20.2   20.1   20.1    20.1
#> MLP              18.2 19.0   19.1   19.6    19.6
#> LSTM             20.0 20.0   19.9   20.0    20.0
#> TCN              19.4 20.2   20.1   19.0    19.4
#> TSR-LSTM         20.1 20.6   21.2   20.9    21.0
#>
#> CO
#>                MEDIAN    LI SEADEC KALMAN Seas-AR
#> Seasonal naive  0.899 0.891  0.892  0.892   0.889
#> TSR             0.938 0.931  0.922  0.919   0.932
#> LightGBM        0.742 0.732  0.671  0.720   0.684
#> MLP             0.738 0.756  0.767  0.740   0.753
#> LSTM            0.887 0.862  0.885  0.860   0.848
#> TCN             0.749 0.742  0.760  0.759   0.738
#> TSR-LSTM        0.780 0.739  0.714  0.738   0.735
#>
#> O3
#>                MEDIAN   LI SEADEC KALMAN Seas-AR
#> Seasonal naive   25.5 25.4   25.4   25.4    25.4
#> TSR              29.4 29.5   29.5   29.5    29.5
#> LightGBM         25.3 25.2   25.5   25.2    25.2
#> MLP              23.1 22.9   23.0   22.8    22.9
#> LSTM             24.0 23.6   23.6   23.6    23.7
#> TCN              22.8 22.7   22.6   22.6    22.6
#> TSR-LSTM         22.1 21.3   21.3   21.3    21.2
```

The next figure shows the change of the RMSE compared with a history
filled with the median.

``` r

median_rmse <- subset(surabaya_forecasts, imputation == "MEDIAN")[c("pollutant", "model", "rmse")]
names(median_rmse)[3] <- "reference"
relative <- merge(surabaya_forecasts, median_rmse)
relative$change <- 100 * (relative$rmse / relative$reference - 1)
relative <- subset(relative, imputation != "MEDIAN")
ggplot(relative, aes(imputation, model, fill = pmax(pmin(change, 40), -40))) +
  geom_tile(color = "white") +
  geom_text(aes(label = sub("^[+-]0$", "0", sprintf("%+.0f", change))), size = 2.4) +
  facet_wrap(~pollutant, nrow = 1) + scale_y_discrete(limits = rev) +
  scale_fill_gradient2(low = "#2471a3", high = "#c0392b", limits = c(-40, 40)) +
  labs(x = NULL, y = NULL, fill = "Change (%)") +
  theme(axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5), panel.grid = element_blank())
```

![Change of the forecast error compared with median imputation, by
pollutant, model and imputation](surabaya-forecasts-fig-change-1.png)

plot of chunk change

``` r

round(xtabs(change ~ pollutant + imputation, aggregate(change ~ pollutant + imputation, relative, mean),
            drop.unused.levels = TRUE), 1)
#>          imputation
#> pollutant    LI SEADEC KALMAN Seas-AR
#>      PM10   0.3    1.5   -1.1     4.0
#>      NO2  -12.1   11.7    4.6   -22.3
#>      SO2    2.4    2.7    1.9     2.1
#>      CO    -1.4   -2.2   -1.8    -2.7
#>      O3    -1.1   -0.9   -1.1    -1.1
```

- **NO2** has a gap of 26 days in November, just before the test period.
  All seven models are best with
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md), and
  the error is on average 22% smaller than with the median. SEADEC and
  the Kalman smoother make the forecasts worse.
- **CO, O3 and SO2** have few missing values close to the test period,
  and the imputation changes the error by less than 3% on average.
- **PM10** has its long gap from April to August. Here
  [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) does
  not help: the median is best for five of the seven models.

``` r

best <- do.call(rbind, lapply(split(surabaya_forecasts, ~ pollutant + model), function(d)
  d[which.min(d$rmse), c("pollutant", "imputation")]))
table(best$pollutant, best$imputation)
#>
#>        MEDIAN LI SEADEC KALMAN Seas-AR
#>   PM10      5  0      0      2       0
#>   NO2       0  0      0      0       7
#>   SO2       4  0      1      1       1
#>   CO        1  0      2      1       3
#>   O3        1  2      0      2       2
```

## Tests

The Diebold-Mariano test compares two forecasts of the same values. The
table counts, for each alternative, the models for which the forecasts
with [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
are significantly better or worse at the 5% level, among the seven
models for each pollutant.

``` r

result <- with(surabaya_forecast_tests, ifelse(p.value >= 0.05, "same", ifelse(statistic < 0, "better", "worse")))
result <- factor(result, c("better", "same", "worse"))
with(surabaya_forecast_tests, ftable(table(pollutant, competitor, result), row.vars = 1))
#>           competitor MEDIAN                LI            SEADEC            KALMAN
#>           result     better same worse better same worse better same worse better same worse
#> pollutant
#> PM10                      0    6     1      1    5     1      1    5     1      0    6     1
#> NO2                       6    1     0      5    2     0      5    2     0      3    4     0
#> SO2                       1    3     3      2    3     2      2    4     1      1    6     0
#> CO                        5    1     1      2    4     1      2    3     2      3    3     1
#> O3                        1    5     1      1    5     1      2    5     0      1    6     0
with(surabaya_forecast_tests, addmargins(table(competitor, result), 1))
#>           result
#> competitor better same worse
#>     MEDIAN     13   16     6
#>     LI         11   19     5
#>     SEADEC     12   19     4
#>     KALMAN      8   25     2
#>     Sum        44   79    17
```

Over all 35 pairs of pollutant and model,
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) is
better than the median 13 times and worse 6 times. Most of the wins are
for NO2 and CO, most of the losses for SO2.

Differences of a few percent should not be overrated. The networks give
different forecasts with another random seed, and the standard deviation
of the RMSE between the two seeds is of the same order as the
differences for O3, SO2 and PM10:

``` r

with(subset(surabaya_forecasts, !is.na(seed_sd)), round(tapply(seed_sd, droplevels(model), mean), 2))
#>      MLP     LSTM      TCN TSR-LSTM
#>     0.29     0.63     0.49     0.72
```

## Example

Forecasts of NO2 by the MLP for the first four days of December, with
the measured values in grey. The forecasts are those that the script
above stores.

``` r

imputations <- levels(surabaya_forecasts$imputation)
example <- do.call(rbind, lapply(imputations, function(i)
  readRDS(file.path(Sys.getenv("DSDI_FORECASTS"), sprintf("NO2_%s.rds", i)))$forecasts))
example <- subset(example, model == "MLP" & origin < 334 * 48 + 4 * 48)
example$time <- as.POSIXct("2018-01-01", tz = "UTC") + 1800 * (example$origin + example$h)
example$imputation <- factor(example$imputation, imputations)
ggplot(example, aes(time)) + geom_line(aes(y = y), color = "grey60", linewidth = 0.4, na.rm = TRUE) +
  geom_line(aes(y = forecast), color = "#c0392b", linewidth = 0.5) +
  facet_wrap(~imputation, ncol = 1) + labs(x = NULL, y = "NO2 (ug/m3)")
```

![Day-ahead forecasts of NO2 by the MLP with histories imputed by five
methods, and the measured values](surabaya-forecasts-fig-example-1.png)

plot of chunk example

With the median, SEADEC and the Kalman smoother the low concentrations
of these days are overestimated by several ug/m3. The reason is the
level of the imputed values in November, which are the recent past of
the first forecasts:

``` r

aqms <- read.csv(Sys.getenv("DSDI_SURABAYA"), check.names = FALSE)
no2  <- aqms[["SUF 1 NO2"]]
past <- no2[1:(334 * 48)]
november <- (304 * 48 + 1):(334 * 48)
gap <- november[is.na(past[november])]
round(c("measured in October" = mean(no2[(273 * 48 + 1):(304 * 48)], na.rm = TRUE),
        "measured on 1 to 20 December" = mean(no2[-seq_along(past)], na.rm = TRUE)), 1)
#>          measured in October measured on 1 to 20 December
#>                          8.6                          4.5
round(sapply(imputations, function(m) mean(impute_series(past, m, c(48, 336))[gap])), 1)
#>  MEDIAN      LI  SEADEC  KALMAN Seas-AR
#>    19.5     8.7    12.8    23.6     7.3
```

The median and the Kalman smoother fill the gap with the level of the
whole year.
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) and
linear interpolation stay at the level of the measured values around the
gap.

## Conclusions

The position of the gaps matters most. If a long gap ends shortly before
the forecast, the imputed values are the input of the model, and their
errors go directly into the forecast. If the gaps are months away, they
only affect the training data, and a simple method may do as well or
better. In
[`vignette("surabaya-imputation")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-imputation.md)
SEADEC is the second best method; here it is the least helpful of the
five. The accuracy of the imputed values and their use for a forecast
are different questions, and it is worth checking both.
