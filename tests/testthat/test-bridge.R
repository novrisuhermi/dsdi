test_that("the bridge equals the Kalman smoother", {
  set.seed(1)
  x <- as.numeric(arima.sim(list(ar = 0.9), 500))
  x[c(1:3, 20, 100:180, 300:303, 498:500)] <- NA
  mu <- mean(x, na.rm = TRUE)
  for (phi in c(0.3, 0.9, 0.99)) {
    b  <- ar1_bridge(x, phi)
    ks <- stats::KalmanSmooth(x - mu, stats::makeARIMA(phi, numeric(), numeric()))
    expect_equal(b$x, ks$smooth[, 1] + mu, tolerance = 1e-10)
    expect_equal(b$variance, ks$var[, 1, 1] * b$sigma2, tolerance = 1e-10)
  }
})

test_that("short gaps are close to interpolation and long gaps return to the mean", {
  x <- c(rep(c(-1, 1), 50), 5, rep(NA, 3), 9, rep(NA, 400), 5, rep(c(-1, 1), 50))
  b <- ar1_bridge(x, 0.999)
  expect_equal(b$x[102:104], 6:8, tolerance = 0.01)
  b <- ar1_bridge(x, 0.5)
  expect_equal(b$x[300], mean(x, na.rm = TRUE), tolerance = 1e-6)
  expect_equal(b$variance[300], b$sigma2 / (1 - 0.5^2), tolerance = 1e-6)
})

test_that("the coefficient is estimated from consecutive pairs", {
  set.seed(2)
  x <- 50 + as.numeric(arima.sim(list(ar = 0.7), 5000))
  x[sample(5000, 1000)] <- NA
  b <- ar1_bridge(x)
  expect_equal(b$phi, 0.7, tolerance = 0.05)
  expect_equal(b$sigma2, 1, tolerance = 0.05)
  expect_equal(ar1_bridge(rep(c(1, NA, 2), 20))$phi, 0)
})

test_that("a complete series is returned unchanged", {
  b <- ar1_bridge(c(2, 1, 3))
  expect_equal(b$x, c(2, 1, 3))
  expect_equal(b$variance, numeric(3))
  expect_error(ar1_bridge(c(1, NA, 2), phi = 1), "from 0 to 0.999")
  expect_error(ar1_bridge(c(NA_real_, NA)), "no observed values")
})
