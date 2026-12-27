# Errors of the bandwidths in Surabaya

Errors of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) with
16 pairs of bandwidths on artificial gaps in the 15 series described in
[surabaya_accuracy](https://novrisuhermi.github.io/dsdi/reference/surabaya_accuracy.md).
In every series, 20% of the observed values were removed in short,
medium or long gaps, twice each. For every station the pair with the
smallest mean error at the two other stations was used in the comparison
of the methods.

## Usage

``` r
surabaya_bandwidth
```

## Format

A data frame with 1,440 rows and the columns `station`, `pollutant`,
`regime`, `rep`, `day` and `week` (the bandwidths) and `nrmse` (see
[surabaya_accuracy](https://novrisuhermi.github.io/dsdi/reference/surabaya_accuracy.md)).

## Examples

``` r
others <- subset(surabaya_bandwidth, station != "SUF 1")
round(xtabs(nrmse ~ day + week, aggregate(nrmse ~ day + week, others, mean)), 4)
#>      week
#> day        2      4      8     16
#>   3.5 0.6242 0.5709 0.5495 0.5375
#>   7   0.5967 0.5457 0.5253 0.5135
#>   14  0.5828 0.5336 0.5141 0.5026
#>   28  0.5803 0.5331 0.5141 0.5027
```
