test_that("the methods agree with imputeTS", {
  skip_if_not_installed("imputeTS")
  x <- as.numeric(marylebone$no2[1:4000])
  week <- ts(x, frequency = 168)
  expect_equal(impute_series(x, "LI"), as.numeric(imputeTS::na_interpolation(x)))
  expect_equal(impute_series(x, "MEAN"), as.numeric(imputeTS::na_mean(x)))
  expect_equal(impute_series(x, "MEDIAN"), as.numeric(imputeTS::na_mean(x, option = "median")))
  expect_equal(impute_series(x, "SS-MEAN", period),
               as.numeric(imputeTS::na_seasplit(week, algorithm = "mean")))
  expect_equal(impute_series(x, "SS-MEDIAN", period),
               as.numeric(imputeTS::na_seasplit(week, algorithm = "mean", option = "median")))
  expect_equal(impute_series(x, "SS-LI", period),
               as.numeric(imputeTS::na_seasplit(week, algorithm = "interpolation")))
})

test_that("every method fills the gaps and keeps the observations", {
  x <- hourly(weeks = 6)
  masked <- replace(x, c(100:103, 400:450), NA)
  for (m in imputation_methods()$method) {
    y <- impute_series(masked, m, period)
    expect_false(anyNA(y), label = m)
    expect_equal(y[-c(100:103, 400:450)], x[-c(100:103, 400:450)], label = m)
    expect_true(all(y >= 0), label = m)
  }
})

test_that("decomposition methods recover a constant daily profile", {
  x <- 10 + rep(sin(2 * pi * (1:24) / 24), 7 * 8)
  masked <- replace(x, 401:403, NA)
  for (m in c("SEADEC", "MSTL-LI"))
    expect_equal(impute_series(masked, m, period), x, tolerance = 0.01, label = m)
})

test_that("positions of the week without data get the value of the whole series", {
  x <- hourly(weeks = 4)
  x[seq(10, length(x), by = 168)] <- NA
  expect_equal(impute_series(x, "SS-MEAN", period)[10], mean(x, na.rm = TRUE))
  expect_equal(impute_series(x, "SS-LI", period)[178], mean(x[c(177, 179)]))
})

test_that("arguments are checked", {
  x <- replace(hourly(weeks = 3), 5, NA)
  expect_error(impute_series(x, "median"), "should be one of")
  expect_error(impute_series(x, "SEADEC"), "per day and per week")
  expect_error(impute_series(x, "LI", bandwidth = c(1, 1)), "only used by")
  expect_error(impute_series(x[1:200], "SEADEC", period), "two weeks")
  expect_equal(impute_series(x, "Seas-AR", period, bandwidth = c(7, 8)), na_dsdi(x, period, c(7, 8)))
})
