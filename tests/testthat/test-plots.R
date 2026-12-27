test_that("the plots can be drawn", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  x <- replace(hourly(), 700:950, NA)
  f <- dsdi(x, period)
  plots <- list(autoplot(f), autoplot(f, range = c(650, 1000)),
                autoplot(f, type = "components"), autoplot(dsdi(x, period, weekly = FALSE), "components"),
                autoplot(dsdi(x, period, remainder = "none")),
                autoplot(rank_methods(subset(surabaya_accuracy, kind == "method"))),
                autoplot(.tuning(subset(surabaya_bandwidth, station != "SUF 1"))))
  for (p in plots) {
    expect_s3_class(p, "ggplot")
    expect_no_warning(ggplot2::ggplotGrob(p))
  }
  expect_error(autoplot(f, range = c(1e6, 2e6)), "no values")
})

test_that("imputed lines meet the neighboring observations", {
  expect_equal(.with_neighbors(1:6, c(FALSE, FALSE, TRUE, TRUE, FALSE, FALSE)), c(NA, 2, 3, 4, 5, NA))
})
