#' Imputation of an autoregressive process of order one
#'
#' Fills the gaps of a stationary AR(1) process with the conditional mean of the
#' missing values given all observed values, and gives the conditional variance.
#' Because of the Markov property only the two observations next to a gap
#' matter, so both have a closed form (see Details). For a Gaussian process
#' they are equal to the output of the fixed-interval Kalman smoother.
#'
#' Let \eqn{a < t < b} be a missing time and its nearest observed neighbors,
#' \eqn{u = \phi^{t-a}} and \eqn{v = \phi^{b-t}}. The conditional mean and
#' variance are
#' \deqn{\hat x_t = \frac{u(1 - v^2)\,x_a + v(1 - u^2)\,x_b}{1 - u^2v^2},
#'   \qquad \gamma_0\frac{(1 - u^2)(1 - v^2)}{1 - u^2v^2},}{%
#'   (u (1 - v^2) x_a + v (1 - u^2) x_b) / (1 - u^2 v^2) and
#'   gamma0 (1 - u^2) (1 - v^2) / (1 - u^2 v^2),}
#' where \eqn{\gamma_0} is the variance of the process. Before the first
#' observation \eqn{u = 0}, and after the last one \eqn{v = 0}. In a long gap
#' the mean returns to the mean of the process and the variance to
#' \eqn{\gamma_0}.
#'
#' @param x Numeric vector with missing values.
#' @param phi Autoregressive coefficient, from 0 to 0.999. By default it is
#'   estimated by least squares from the pairs of consecutive observations
#'   (0 if there are fewer than ten pairs).
#' @return A list with the completed series `x`, the conditional `variance` (0
#'   at observed values), `phi` and the innovation variance `sigma2`. The mean
#'   of the process is estimated by the mean of the observed values.
#' @examples
#' set.seed(1)
#' x <- as.numeric(arima.sim(list(ar = 0.9), 60))
#' x[21:40] <- NA
#' b <- ar1_bridge(x)
#' b$phi
#' round(b$x[19:42], 2)
#' round(sqrt(b$variance[19:42]), 2)
#' @export
ar1_bridge <- function(x, phi = NULL) {
  x  <- .series(x)
  mu <- mean(x, na.rm = TRUE)
  r  <- x - mu
  if (is.null(phi)) phi <- .estimate_phi(r) else .number(phi, "phi", 0, 0.999)
  e  <- r[-1] - phi * r[-length(r)]
  sigma2 <- if (all(is.na(e))) mean(r^2, na.rm = TRUE) * (1 - phi^2) else mean(e^2, na.rm = TRUE)
  gamma0 <- sigma2 / (1 - phi^2)
  variance <- numeric(length(x))

  miss <- which(is.na(x))
  if (length(miss)) {
    obs  <- which(!is.na(x))
    k    <- findInterval(miss, obs)
    a    <- obs[pmax(k, 1)]
    b    <- obs[pmin(k + 1, length(obs))]
    u    <- ifelse(k > 0, phi^(miss - a), 0)
    v    <- ifelse(k < length(obs), phi^(b - miss), 0)
    x[miss] <- mu + (u * (1 - v^2) * r[a] + v * (1 - u^2) * r[b]) / (1 - u^2 * v^2)
    variance[miss] <- gamma0 * (1 - u^2) * (1 - v^2) / (1 - u^2 * v^2)
  }
  list(x = x, variance = variance, phi = phi, sigma2 = sigma2)
}

# Least-squares estimate for a process with mean zero, limited to [0, 0.999]
.estimate_phi <- function(r) {
  past <- r[-length(r)]
  now  <- r[-1]
  pair <- !is.na(past) & !is.na(now)
  if (sum(pair) < 10) return(0)
  min(max(sum(now[pair] * past[pair]) / sum(past[pair]^2), 0), 0.999)
}
