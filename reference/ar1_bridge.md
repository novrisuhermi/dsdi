# Imputation of an autoregressive process of order one

Fills the gaps of a stationary AR(1) process with the conditional mean
of the missing values given all observed values, and gives the
conditional variance. Because of the Markov property only the two
observations next to a gap matter, so both have a closed form (see
Details). For a Gaussian process they are equal to the output of the
fixed-interval Kalman smoother.

## Usage

``` r
ar1_bridge(x, phi = NULL)
```

## Arguments

- x:

  Numeric vector with missing values.

- phi:

  Autoregressive coefficient, from 0 to 0.999. By default it is
  estimated by least squares from the pairs of consecutive observations
  (0 if there are fewer than ten pairs).

## Value

A list with the completed series `x`, the conditional `variance` (0 at
observed values), `phi` and the innovation variance `sigma2`. The mean
of the process is estimated by the mean of the observed values.

## Details

Let \\a \< t \< b\\ be a missing time and its nearest observed
neighbors, \\u = \phi^{t-a}\\ and \\v = \phi^{b-t}\\. The conditional
mean and variance are \$\$\hat x_t = \frac{u(1 - v^2)\\x_a + v(1 -
u^2)\\x_b}{1 - u^2v^2}, \qquad \gamma_0\frac{(1 - u^2)(1 - v^2)}{1 -
u^2v^2},\$\$ where \\\gamma_0\\ is the variance of the process. Before
the first observation \\u = 0\\, and after the last one \\v = 0\\. In a
long gap the mean returns to the mean of the process and the variance to
\\\gamma_0\\.

## Examples

``` r
set.seed(1)
x <- as.numeric(arima.sim(list(ar = 0.9), 60))
x[21:40] <- NA
b <- ar1_bridge(x)
b$phi
#> [1] 0.7995574
round(b$x[19:42], 2)
#>  [1]  0.08  0.08  0.34  0.55  0.72  0.85  0.96  1.04  1.10  1.15  1.18  1.20
#> [13]  1.20  1.20  1.19  1.16  1.12  1.07  1.00  0.90  0.78  0.63  0.44 -0.08
round(sqrt(b$variance[19:42]), 2)
#>  [1] 0.00 0.00 0.92 1.18 1.32 1.40 1.45 1.48 1.50 1.51 1.52 1.52 1.52 1.52 1.51
#> [16] 1.50 1.48 1.45 1.40 1.32 1.18 0.92 0.00 0.00
```
