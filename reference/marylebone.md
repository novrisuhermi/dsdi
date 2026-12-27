# Hourly air quality at Marylebone Road, London

Hourly concentrations of nitrogen dioxide and ozone at the monitoring
station Marylebone Road, beside one of the busiest roads of central
London, in 2002 and 2003. The NO2 record has 70 gaps; the longest, in
July and August 2003, lasts 444 hours. The first value is from a
Tuesday.

## Usage

``` r
marylebone
```

## Format

A data frame with 17,520 rows and three columns:

- time:

  start of the hour (UTC)

- no2, o3:

  concentrations in parts per billion

## Source

London Air Quality Archive, <https://www.londonair.org.uk>. Taken from
the data set `mydata` of the package 'openair' (Copyright (c) openair
authors, MIT license, <https://openair-project.github.io/openair/>).

## Examples

``` r
gap_summary(marylebone[c("no2", "o3")], period = c(24, 168))
#>   series     n missing  percent gaps median longest percent_long
#> 1    no2 17520     684 3.904110   70      2     444     82.01754
#> 2     o3 17520     585 3.339041  217      1     173     53.33333
```
