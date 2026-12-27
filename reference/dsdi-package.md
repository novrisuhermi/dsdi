# dsdi: Double-Seasonal Decomposition Imputation of Time Series

Imputes missing values in series with a daily and a weekly cycle, such
as hourly or half-hourly records of air quality, traffic or electricity
demand.

## Details

- [`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
  decomposes a series and imputes its missing values,
  [`na_dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md)
  returns only the completed series, and
  [autoplot()](https://novrisuhermi.github.io/dsdi/reference/autoplot.dsdi.md)
  and
  [augment()](https://novrisuhermi.github.io/dsdi/reference/dsdi-methods.md)
  show the result.

- [`tune_bandwidth()`](https://novrisuhermi.github.io/dsdi/reference/tune_bandwidth.md)
  selects the two bandwidths of the method.

- [`impute_series()`](https://novrisuhermi.github.io/dsdi/reference/impute_series.md)
  has nine other methods, and
  [`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md)
  compares methods on artificial gaps, which can also be drawn with
  [`sample_gaps()`](https://novrisuhermi.github.io/dsdi/reference/sample_gaps.md).
  [`rank_methods()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md)
  and
  [`paired_tests()`](https://novrisuhermi.github.io/dsdi/reference/rank_methods.md)
  test the differences.

- [`gap_summary()`](https://novrisuhermi.github.io/dsdi/reference/gap_summary.md)
  describes the missing values of a series.

- [`ar1_bridge()`](https://novrisuhermi.github.io/dsdi/reference/ar1_bridge.md)
  imputes an autoregressive process in closed form.

Start with
[`vignette("dsdi")`](https://novrisuhermi.github.io/dsdi/articles/dsdi.md).
The method is explained in
[`vignette("method")`](https://novrisuhermi.github.io/dsdi/articles/method.md),
and a comparison with other methods on air quality data from Surabaya in
[`vignette("surabaya-imputation")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-imputation.md)
and
[`vignette("surabaya-forecasts")`](https://novrisuhermi.github.io/dsdi/articles/surabaya-forecasts.md).

## See also

Useful links:

- <https://novrisuhermi.github.io/dsdi/>

- <https://github.com/novrisuhermi/dsdi>

- Report bugs at <https://github.com/novrisuhermi/dsdi/issues>

## Author

**Maintainer**: Novri Suhermi <novri.suhermi@its.ac.id>
([ORCID](https://orcid.org/0000-0002-8016-5803)) \[copyright holder\]

Authors:

- Novri Suhermi <novri.suhermi@its.ac.id>
  ([ORCID](https://orcid.org/0000-0002-8016-5803)) \[copyright holder\]

- Achmad Choiruddin ([ORCID](https://orcid.org/0000-0003-2568-2274))

- Zanzabila Rehanisya Firdhani

- Rahmatin Nur Amalia

Other contributors:

- openair authors (data set marylebone) \[copyright holder\]
