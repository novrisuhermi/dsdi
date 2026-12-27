test_that("the moving average removes both cycles and keeps a linear trend", {
  t <- seq_len(168 * 6)
  x <- 3 + 0.01 * t + sin(2 * pi * t / 24) + 0.5 * cos(2 * pi * t / 168)
  inner <- 85:(length(t) - 84)
  expect_equal(.moving_average(x, 168)[inner], (3 + 0.01 * t)[inner])
  expect_equal(.moving_average(x[1:500], 7)[4:497],
               as.numeric(stats::filter(x[1:500], rep(1 / 7, 7)))[4:497])
})

test_that("the moving average uses observed values only", {
  set.seed(1)
  x <- rnorm(2000)
  x[sample(2000, 500)] <- NA
  x[700:1000] <- NA
  w    <- c(0.5, rep(1, 167), 0.5) / 168
  conv <- function(v) as.numeric(stats::filter(c(numeric(84), v, numeric(84)), w))[85:2084]
  weight <- conv(as.numeric(!is.na(x)))
  direct <- ifelse(weight >= 0.25 - 1e-12, conv(ifelse(is.na(x), 0, x)) / weight, NA)
  expect_equal(.moving_average(x, 168), .interpolate(direct))
  expect_warning(m <- .moving_average(replace(rep(NA_real_, 1000), 500, 2), 168), "constant")
  expect_equal(m, rep(2, 1000))
})

test_that("interpolation is constant at the ends", {
  expect_equal(.interpolate(c(NA, 1, NA, 3, NA)), c(1, 1, 2, 3, 3))
  expect_equal(.interpolate(c(NA, 5, NA)), c(5, 5, 5))
})

test_that("the components add up and are centered", {
  x <- hourly()
  x[c(300:320, 700:950)] <- NA
  f <- dsdi(x, period)
  total <- f$trend + f$daily + f$weekly + f$remainder
  obs <- !is.na(x)
  expect_equal(total[obs], log1p(x[obs] / f$scale))
  expect_equal(colSums(matrix(f$daily, 24)), numeric(70))
  weekly <- array(f$weekly, c(24, 7, 10))
  expect_equal(apply(weekly, c(1, 3), sum), matrix(0, 24, 10))
})

test_that("a series without noise is recovered in a gap of one week", {
  x <- hourly(weeks = 16, sd = 0)
  masked <- replace(x, 1200:1367, NA)
  expect_equal(na_dsdi(masked, period, c(Inf, Inf), passes = 20), x, tolerance = 0.01)
})
