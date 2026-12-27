period <- c(24, 168)

# `weeks` weeks of hourly data with a trend, a daily and a weekly cycle and
# AR(1) noise with standard deviation `sd`
hourly <- function(weeks = 10, sd = 0.2, seed = 1) {
  t   <- seq_len(168 * weeks)
  day <- sin(2 * pi * t / 24) + 0.4 * cos(4 * pi * t / 24)
  week <- 0.5 * (((t - 1) %/% 24) %% 7 >= 5) * cos(2 * pi * t / 24)
  set.seed(seed)
  noise <- if (sd > 0) sd * sqrt(1 - 0.8^2) * as.numeric(arima.sim(list(ar = 0.8), length(t))) else 0
  exp(3 + 0.0002 * t + 0.4 * (day + week) + noise)
}
