test_that("only missing values change", {
  x <- hourly()
  gap <- c(1:5, 300:320, 700:950, 1676:1680)
  masked <- replace(x, gap, NA)
  y <- na_dsdi(masked, period)
  expect_false(anyNA(y))
  expect_equal(y[-gap], x[-gap])
  expect_true(all(y >= 0))
  expect_equal(na_dsdi(x, period), x)
})

test_that("the attributes of the series are kept", {
  x <- replace(hourly(), 300:320, NA)
  y <- na_dsdi(ts(x, frequency = 24, start = c(3, 1)), period)
  expect_s3_class(y, "ts")
  expect_equal(tsp(y), tsp(ts(x, frequency = 24, start = c(3, 1))))
  m <- forecast::msts(x, period)
  expect_equal(as.numeric(na_dsdi(m)), na_dsdi(x, period))
  expect_equal(na_dsdi(replace(x, 300:320, NaN), period), na_dsdi(x, period))
})

test_that("the result does not depend on the unit", {
  x <- replace(hourly(), 700:950, NA)
  expect_equal(na_dsdi(1000 * x, period), 1000 * na_dsdi(x, period))
})

test_that("the variants differ in the intended component", {
  x <- replace(hourly(), 700:950, NA)
  expect_equal(dsdi(x, period, weekly = FALSE)$weekly, numeric(length(x)))
  none <- dsdi(x, period, remainder = "none")
  expect_equal(none$remainder[700:950], numeric(251))
  expect_true(all(is.na(none$variance)))
  static <- dsdi(x, period, c(Inf, Inf))
  expect_equal(static$daily[1:24], static$daily[1177:1200])
  linear <- dsdi(x, period, remainder = "linear")$remainder[699:951]
  expect_equal(diff(linear, differences = 2), numeric(251))
})

test_that("series with negative values need another transform", {
  x <- replace(log(hourly()) - 3, 700:950, NA)
  expect_warning(dsdi(x, period), "Negative values")
  y <- na_dsdi(x, period, transform = "none", lower = -Inf)
  expect_lt(min(y[700:950]), 0)
})

test_that("arguments are checked", {
  x <- replace(hourly(), 5, NA)
  expect_error(dsdi(x), "per day and per week")
  expect_error(dsdi(x, c(24, 100)), "multiple of the first")
  expect_error(dsdi(x[1:300], period), "at least two weeks")
  expect_error(dsdi(x, period, bandwidth = 14), "two positive numbers")
  expect_error(dsdi(x, period, time = 1:3), "one value for every value")
  expect_error(dsdi(rep(NA_real_, 1000), period), "no observed values")
  expect_error(dsdi(replace(x, 7, Inf), period), "infinite")
  expect_error(dsdi(letters, period), "numeric")
  expect_error(dsdi(cbind(x, x), period), "single series")
})

test_that("the methods describe the fit", {
  x <- replace(hourly(), 700:950, NA)
  time <- as.POSIXct("2024-01-01", tz = "UTC") + 3600 * seq_along(x)
  f <- dsdi(x, period, time = time)
  a <- augment(f)
  expect_equal(a$time, time)
  expect_equal(which(a$missing), 700:950)
  expect_true(all(a$lower[700:950] < a$imputed[700:950] & a$imputed[700:950] < a$upper[700:950]))
  expect_true(all(is.na(a$lower[-(700:950)])))
  g <- glance(f)
  expect_equal(c(g$missing, g$gaps, g$longest), c(251, 1, 251))
  expect_output(print(f), "251 values \\(14.9%\\) in 1 gap, the longest of 251 values")
  expect_output(print(summary(f)), "Standard deviations")
  expect_output(print(dsdi(hourly(), period, weekly = FALSE)), "Missing:    none")
})

test_that("the limits cover the removed values about as often as stated", {
  x <- hourly(weeks = 40, sd = 0.3)
  i <- gap_index(sample_gaps(x, 0.2, c(25, 100), seed = 1))
  a <- augment(dsdi(replace(x, i, NA), period, c(28, 16)))
  expect_gt(mean(x[i] > a$lower[i] & x[i] < a$upper[i]), 0.88)
})
