# Scripts of the Surabaya case study

These scripts compute the data sets `surabaya_bandwidth`, `surabaya_accuracy`,
`surabaya_forecasts` and `surabaya_forecast_tests`. Run them in this order from the
root folder of the repository, with the package installed:

```sh
export DSDI_SURABAYA=/path/to/aqms_surabaya_2018.csv
Rscript data-raw/surabaya/1-bandwidth.R    # about 3 minutes
Rscript data-raw/surabaya/2-accuracy.R     # about 10 minutes; needs imputeTS
Rscript data-raw/surabaya/3-forecasts.R    # about 40 minutes; needs lightgbm and keras3
```

The measurements are not in the repository; `setup.R` describes the expected file. The
positions of the artificial gaps are in the data set `surabaya_gaps` of the package, so
every run uses the same gaps.

The forecasts were computed with R 4.3.3, lightgbm 4.7.0 and keras3 1.5.1 with Keras
3.15.1 and TensorFlow 2.21 on one processor core. With these versions the results are
reproduced exactly. With Keras 3.16.0 the forecasts of the neural networks differ, and
the errors change; in a test with NO2 by 1 to 5%.
