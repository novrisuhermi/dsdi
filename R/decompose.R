# Linear interpolation, constant before the first and after the last value.
.interpolate <- function(x) {
  i <- which(!is.na(x))
  if (length(i) == length(x)) return(x)
  if (length(i) == 1) return(rep(x[i], length(x)))
  x[-i] <- stats::approx(i, x[i], xout = seq_along(x)[-i], rule = 2)$y
  x
}

# Centered moving average over one period, from the observed values. For an
# even period the two ends have half weight, so that every position of the
# cycle has the same total weight. Where less than `min_share` of the weight is
# observed, the average is interpolated.
.moving_average <- function(x, period, min_share = 0.25) {
  n    <- length(x)
  h    <- period %/% 2
  half <- period %% 2 == 0
  obs  <- !is.na(x)
  i    <- seq_len(n) + h
  # twice the weighted sum, so that the count of observed values is an integer
  window_sum <- function(v) {
    v  <- c(numeric(h), v, numeric(h))
    cs <- c(0, cumsum(v))
    2 * (cs[i + h + 1] - cs[i - h]) - half * (v[i - h] + v[i + h])
  }
  count <- window_sum(as.numeric(obs))
  ma    <- window_sum(ifelse(obs, x, 0)) / count
  ma[count < 2 * period * min_share] <- NA
  if (all(is.na(ma))) {
    warning("Every week has less than a quarter of its values; the trend is constant.",
            call. = FALSE)
    return(rep(mean(x, na.rm = TRUE), n))
  }
  .interpolate(ma)
}

# Smooths every position of the cycle across cycles with a Gaussian kernel.
# Returns a matrix with one row per cycle; positions without data get 0.
.smooth_cycles <- function(r, period, bandwidth) {
  cycles <- ceiling(length(r) / period)
  v   <- matrix(c(r, rep(NA, cycles * period - length(r))), cycles, period, byrow = TRUE)
  obs <- !is.na(v)
  v[!obs] <- 0
  d <- seq_len(cycles)
  k <- exp(-outer(d, d, "-")^2 / (2 * bandwidth^2))
  weight <- k %*% obs
  s <- (k %*% v) / weight
  s[weight < 1e-300] <- 0
  s
}

# Removes from the weekly profiles what all days of the week have in common.
.center_week <- function(w, period) {
  days <- period[2] / period[1]
  common <- rowMeans(array(w, c(nrow(w), period[1], days)), dims = 2)
  w - rep(common, times = days)
}

.unfold <- function(s, n) as.vector(t(s))[seq_len(n)]

.decompose <- function(z, period, bandwidth, weekly, passes) {
  n <- length(z)
  daily <- week <- numeric(n)
  trend <- .moving_average(z, period[2])
  for (i in seq_len(passes)) {
    d <- .smooth_cycles(z - trend - week, period[1], bandwidth[1])
    daily <- .unfold(d - rowMeans(d), n)
    if (weekly) {
      w <- .smooth_cycles(z - trend - daily, period[2], bandwidth[2])
      week <- .unfold(.center_week(w, period), n)
    }
    trend <- .moving_average(z - daily - week, period[2])
  }
  list(trend = trend, daily = daily, weekly = week, remainder = z - trend - daily - week)
}
