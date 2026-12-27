test_that("sampled gaps have the right size and never touch missing values", {
  x <- marylebone$no2
  g <- sample_gaps(x, 0.2, c(3, 24), seed = 1)
  i <- gap_index(g)
  expect_true(all(g$length >= 3 & g$length <= 24))
  expect_equal(length(i) / sum(!is.na(x)), 0.2, tolerance = 0.01)
  expect_false(anyNA(x[i]))
  expect_false(anyDuplicated(i) > 0)
  masked <- replace(x, i, NA)
  expect_equal(sort(.gap_lengths(masked)), sort(c(.gap_lengths(x), g$length)))
  expect_false(anyNA(masked[c(g$start - 1, g$start + g$length)]))
})

test_that("the seed makes gaps reproducible without changing the generator", {
  x <- hourly()
  set.seed(5)
  a <- runif(1)
  set.seed(5)
  g1 <- sample_gaps(x, 0.1, c(1, 4), seed = 3)
  expect_equal(runif(1), a)
  expect_equal(sample_gaps(x, 0.1, c(1, 4), seed = 3), g1)
})

test_that("a rate that cannot be reached gives a warning", {
  expect_warning(sample_gaps(rep(c(1, 2, 3, NA), 20), 0.9, c(1, 1), seed = 1), "could be removed")
  expect_error(sample_gaps(1:10, 0.1, c(4, 1)), "shortest and the longest")
  expect_error(sample_gaps(1:10, 0.1, c(1, 20)), "shorter than")
})

test_that("gap_index lists the removed positions", {
  expect_equal(gap_index(data.frame(start = c(3, 10), length = c(1, 3))), c(3L, 10:12))
  expect_error(gap_index(1:3), "columns")
})

test_that("the regimes are up to two hours, a day and a week", {
  expect_equal(gap_regimes(c(48, 336)), list(short = c(1, 4), medium = c(5, 48), long = c(49, 336)))
  expect_equal(gap_regimes(c(24, 168)), list(short = c(1, 2), medium = c(3, 24), long = c(25, 168)))
})

test_that("gap_summary counts gaps", {
  s <- gap_summary(list(a = c(1, NA, NA, 4, NA), b = 1:5), period = 1)
  expect_equal(s$missing, c(3, 0))
  expect_equal(s$gaps, c(2, 0))
  expect_equal(s$longest, c(2, 0))
  expect_equal(s$percent_long, c(200 / 3, 0))
  expect_equal(gap_summary(marylebone$no2)$longest, 444)
})
