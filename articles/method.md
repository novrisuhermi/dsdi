# How the method works

This vignette explains the steps of
[`dsdi()`](https://novrisuhermi.github.io/dsdi/reference/dsdi.md) with
their equations and checks each of them numerically. The method, called
Seas-AR, is a seasonal decomposition with an autoregressive bridge.

``` r

library(dsdi)
library(ggplot2)
x      <- marylebone$no2
period <- c(24, 168)
fit    <- dsdi(x, period, time = marylebone$time)
```

## Notation

Let y_1,\dots,y_n\ge0 be a series with s_1 observations per day and s_2
per week, here s_1=24 and s_2=168. \mathcal O is the set of the observed
times, and \delta_t=1 if t\in\mathcal O and \delta_t=0 otherwise. The
time t belongs to day k(t) and week \ell(t).

## Step 1: transform

Concentrations are positive and skewed, and their daily cycle is
stronger when the level is high. The method therefore works on

z_t=\log\left(1+\frac{y_t}{m}\right),\qquad
m=\operatorname{median}\\y_s:s\in\mathcal O\\.

This is defined for y_t=0 and does not depend on the unit of the series:

``` r

all.equal(na_dsdi(1000 * x, period), 1000 * na_dsdi(x, period))
#> [1] TRUE
```

## Step 2: decomposition

The transformed series is split into

z_t=T_t+D_t+W_t+R_t

with a trend T, a daily profile D, a deviation W of every day of the
week from the daily profile, and a remainder R. The usual
decompositions, such as STL, need a complete series. Here every average
is taken over the observed values only, so the gaps do not have to be
filled first.

**Trend.** The trend is a centered moving average over one week. For a
series u (first u=z, later u=z-D-W),

T_t=\frac{\sum\_{j=-s_2/2}^{s_2/2}w_j\\\delta\_{t+j}\\u\_{t+j}}{\sum\_{j=-s_2/2}^{s_2/2}w_j\\\delta\_{t+j}},

where the weights are equal except for the two ends, which have half the
weight. Without gaps this average removes every component with a period
of a day or a week. Where less than a quarter of the weight is observed,
in the middle of long gaps, T is interpolated linearly.

**Daily profile.** The values z_t-T_t-W_t are arranged with one row per
day and one column per time of day. Every column is smoothed across days
with a Gaussian kernel,

\tilde
D\_{k,i}=\frac{\sum\_{k'}K\left(\frac{k-k'}{h_D}\right)\delta\_{k',i}\\(z-T-W)\_{k',i}}
{\sum\_{k'}K\left(\frac{k-k'}{h_D}\right)\delta\_{k',i}},\qquad
K(u)=e^{-u^2/2},

and the mean of every row is subtracted, so that the profile of a day
sums to zero. The bandwidth h_D, in days, controls how fast the profile
may change over the year.

**Weekly deviation.** In the same way, z_t-T_t-D_t is arranged with one
row per week and one column per position in the week, and smoothed
across weeks with the bandwidth h_W. At every time of day the mean over
the seven days is subtracted. What all days have in common stays in D,
and W contains only the differences between the days of the week.

The three components are updated in turn, three times by default
(`passes`). They add up to the transformed series, and both profiles are
centered:

``` r

a <- augment(fit)
observed <- !a$missing
max(abs(with(a, trend + daily + weekly + remainder)[observed] - log1p(x / fit$scale)[observed]))
#> [1] 2.220446e-16
max(abs(colSums(matrix(a$daily, 24))))
#> [1] 1.275022e-16
```

The profile changes slowly over the year. The figure shows it in four
months:

``` r

utc    <- function(x) as.POSIXct(x, tz = "UTC")
months <- c("2003-01-15", "2003-04-15", "2003-07-15", "2003-10-15")
shown  <- do.call(rbind, lapply(months, function(d) {
  i <- match(utc(d), marylebone$time) + 0:23
  data.frame(day = format(utc(d), "%B"), hour = 0:23, daily = a$daily[i])
}))
shown$day <- factor(shown$day, unique(shown$day))
ggplot(shown, aes(hour, daily, color = day)) + geom_line() +
  scale_x_continuous(breaks = seq(0, 24, 6)) +
  labs(x = "Hour (UTC)", y = "Daily profile (log scale)", color = NULL) +
  theme_minimal()
```

![Daily profiles of NO2 on 15 January, April, July and October
2003](method-fig-profiles-1.png)

plot of chunk profiles

In July the highest values are in the afternoon, in October in the
morning. A profile that is the same all year would miss this.

## Step 3: the remainder

The remainder is persistent: a polluted hour is usually followed by
another one. It is modeled as an autoregressive process R_t=\phi
R\_{t-1}+\varepsilon_t with \phi estimated by least squares from the
pairs of consecutive observations. For a missing time t with the nearest
observed neighbors a\<t\<b,
[`ar1_bridge()`](https://novrisuhermi.github.io/dsdi/reference/ar1_bridge.md)
computes

\hat
R_t=\frac{\phi^{t-a}\left(1-\phi^{2(b-t)}\right)R_a+\phi^{b-t}\left(1-\phi^{2(t-a)}\right)R_b}
{1-\phi^{2(b-a)}}.

This is the conditional mean \mathrm E\[R_t\mid R_s,s\in\mathcal O\] of
a stationary Gaussian process. Given R_a and R_b, the value R_t does not
depend on the other observations (Markov property), and with
\operatorname{Cov}(R_s,R_u)=\gamma_0\phi^{\|s-u\|} the usual formulas
for conditional normal distributions give the weights above and the
variance

\operatorname{Var}(R_t\mid R_a,R_b)=\gamma_0\\
\frac{\left(1-\phi^{2(t-a)}\right)\left(1-\phi^{2(b-t)}\right)}{1-\phi^{2(b-a)}}.

The Kalman smoother computes the same quantities recursively. The two
agree up to rounding:

``` r

set.seed(1)
r <- as.numeric(arima.sim(list(ar = 0.9), 2000))
r[c(1:9, 100:180, 500:503, 1990:2000)] <- NA
bridge   <- ar1_bridge(r, phi = 0.9)
mu       <- mean(r, na.rm = TRUE)
smoother <- KalmanSmooth(r - mu, makeARIMA(phi = 0.9, theta = numeric(), Delta = numeric()))
max(abs(bridge$x - (smoother$smooth[, 1] + mu)))
#> [1] 4.440892e-16
max(abs(bridge$variance / bridge$sigma2 - smoother$var[, 1, 1]))
#> [1] 2.664535e-15
```

The formula shows how the imputation depends on the length of the gap.
If \phi is close to one and the gap is short, \hat R_t is almost a
straight line between the neighbors. In a long gap both terms decay,
\hat R_t goes to zero and the imputed values become T_t+D_t+W_t.

``` r

gap <- function(m, phi) {
  b <- ar1_bridge(c(rep(c(1, -1), 50), 1, rep(NA, m), 0.6, rep(c(-1, 1), 50)), phi)
  i <- 101:(m + 102)
  data.frame(gap = paste(m, "values"), position = (i - 101) / (m + 1), value = b$x[i],
             phi = factor(phi))
}
d <- do.call(rbind, Map(gap, rep(c(3, 24, 168), each = 2), rep(c(0.84, 0.98), 3)))
d$gap <- factor(d$gap, unique(d$gap))
ggplot(d, aes(position, value, color = phi)) + geom_line() + facet_wrap(~gap) +
  scale_x_continuous(breaks = c(0, 1), labels = c("before", "after")) +
  labs(x = "Position in the gap", y = "Remainder", color = expression(phi)) +
  theme_minimal() + theme(panel.spacing.x = unit(2, "lines"))
```

![Imputed remainder in gaps of 3, 24 and 168 values for two
autoregressive coefficients](method-fig-bridge-1.png)

plot of chunk bridge

## Step 4: back to the original scale

The imputed values are

\hat y_t=\max\left\\0,\\m\left\[\exp(T_t+D_t+W_t+\hat
R_t)-1\right\]\right\\,

and observed values are not changed. The limits that
[`augment()`](https://generics.r-lib.org/reference/augment.html) returns
come from the conditional variance of the remainder, transformed back in
the same way.

## Related methods

Some simpler methods are special or limiting cases:

- With `bandwidth = c(Inf, Inf)` the profiles are the same over the
  whole series. The imputation is then similar to filling every hour of
  the week with its mean, but it also has a trend and works on the log
  scale.
- With `remainder = "none"` a gap is filled with the profile alone.
- With `remainder = "linear"` the deseasonalized series is interpolated,
  as in seasonal decomposition methods such as
  [`imputeTS::na_seadec()`](https://SteffenMoritz.github.io/imputeTS/reference/na_seadec.html).
  In long gaps the interpolated remainder does not return to the
  profile.

## Computing time

All steps have closed forms. The moving average takes time proportional
to the length of the series. The kernel smoothing takes time
proportional to the length times the number of days, which matters only
for very long series.

``` r

system.time(for (i in 1:10) dsdi(x, period))[["elapsed"]] / 10   # seconds for two years
#> [1] 0.0866
```
