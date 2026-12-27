# Artificial gaps of the comparisons in Surabaya

Positions of the values that were removed from the 15 series described
in
[surabaya_accuracy](https://novrisuhermi.github.io/dsdi/reference/surabaya_accuracy.md).
They were drawn once and stored, so that the comparisons can be repeated
with the same gaps, also with other methods.

## Usage

``` r
surabaya_gaps
```

## Format

A data frame with 171,164 rows and the columns `experiment`
(`"bandwidth"` for
[surabaya_bandwidth](https://novrisuhermi.github.io/dsdi/reference/surabaya_bandwidth.md)
or `"accuracy"` for
[surabaya_accuracy](https://novrisuhermi.github.io/dsdi/reference/surabaya_accuracy.md)),
`station`, `pollutant`, `regime`, `rate`, `rep`, `start` (position of
the first removed value; 1 is 00:30 on 1 January) and `length`.

## See also

[`gap_index()`](https://novrisuhermi.github.io/dsdi/reference/sample_gaps.md),
[`benchmark_imputation()`](https://novrisuhermi.github.io/dsdi/reference/benchmark_imputation.md)

## Examples

``` r
one <- subset(surabaya_gaps, experiment == "accuracy" & station == "SUF 1" &
                pollutant == "NO2" & regime == "long" & rate == 0.1 & rep == 1)
one[c("start", "length")]
#>       start length
#> 55948   359     71
#> 55949   648     56
#> 55950   952     84
#> 55951  1615     67
#> 55952  1897     64
#> 55953  2462     63
#> 55954  2744     61
#> 55955  3640     61
#> 55956  3920     59
#> 55957  4117     70
#> 55958  4408     56
#> 55959  4763     50
#> 55960  5011     83
#> 55961  5293     61
#> 55962  5411     64
#> 55963  5673     64
#> 55964  5997     78
#> 55965  6277     62
#> 55966  6566     66
#> 55967  7376     54
#> 55968  7962     58
#> 55969 12138     54
#> 55970 16629     69
```
