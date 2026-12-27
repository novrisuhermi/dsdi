# Day-ahead forecasts for 1 to 20 December at SUF 1 with histories imputed by
# five methods, and their Diebold-Mariano tests. Needs lightgbm and keras3 with
# TensorFlow; about 40 minutes on one processor core. The forecasts are stored
# per pollutant and imputation in the folder "forecasts", so that an
# interrupted run can be continued.
source("data-raw/surabaya/setup.R")

models <- c("Seasonal naive", "TSR", "LightGBM", "MLP", "LSTM", "TCN", "TSR-LSTM")
imputations <- c("MEDIAN", "LI", "SEADEC", "KALMAN", "Seas-AR")
seeds <- 1:2

# An origin is the number of values available when a forecast is issued; the
# targets are the next 48 values.
h         <- 48L
test_from <- 334L * 48L                                  # 1 December
valid     <- seq(304L * 48L, test_from - h, by = 2)      # November
train     <- seq(672L, 304L * 48L - h, by = 6)           # 15 January to 31 October
test      <- test_from + 48L * 0:19

time_of_day <- function(i) (i - 1) %% 48L
day_of_week <- function(i) ((i - 1) %/% 48L) %% 7L

# Time series regression: linear trend, half-hour dummies and weekday dummies
tsr_design <- function(i) {
  dummies <- function(v, k) outer(v, seq_len(k), "==") + 0
  cbind(1, (i - 1) / 1e4, dummies(time_of_day(i), 47), dummies(day_of_week(i), 6))
}
tsr_fit     <- function(y) qr.coef(qr(tsr_design(seq_along(y))), y)
tsr_predict <- function(b, i) drop(tsr_design(i) %*% ifelse(is.na(b), 0, b))

# LightGBM: one model for all horizons. The means of the last day and week come
# from cumulative sums; in histories with long constant stretches the splits of
# the trees depend on the rounding of these means.
tree_features <- function(y, origin, total = c(0, cumsum(y))) {
  i <- origin + seq_len(h)
  last <- function(k) (total[origin + 1] - total[origin + 1 - k]) / k
  cbind(h = seq_len(h) - 1, time = time_of_day(i), day = day_of_week(i),
        lag1 = y[origin], lag2 = y[origin - 1], lag3 = y[origin - 2], lag6 = y[origin - 5],
        lag12 = y[origin - 11], back48 = y[i - 48], back96 = y[i - 96], back336 = y[i - 336],
        back672 = y[i - 672], mean_day = last(48), mean_week = last(336))
}
stack_rows <- function(y, origins) {
  total <- c(0, cumsum(y))
  do.call(rbind, lapply(origins, function(o) tree_features(y, o, total)))
}
targets    <- function(y, origins) t(sapply(origins, function(o) y[o + seq_len(h)]))

forecast_lightgbm <- function(history, observed, at_origin) {
  y_valid <- as.vector(t(targets(observed, valid)))
  ok  <- !is.na(y_valid)
  dtr <- lightgbm::lgb.Dataset(stack_rows(history, train), label = as.vector(t(targets(history, train))))
  dva <- lightgbm::lgb.Dataset.create.valid(dtr, stack_rows(history, valid)[ok, ], label = y_valid[ok])
  fit <- lightgbm::lgb.train(
    list(objective = "regression", learning_rate = 0.03, num_leaves = 31L, min_data_in_leaf = 50L,
         bagging_fraction = 0.8, bagging_freq = 1L, feature_fraction = 0.9, lambda_l2 = 1,
         num_threads = 1L, verbose = -1L, seed = 1L),
    dtr, nrounds = 2000L, valids = list(valid = dva), early_stopping_rounds = 100L, verbose = -1L)
  x <- do.call(rbind, Map(tree_features, at_origin, test))
  matrix(predict(fit, x), ncol = h, byrow = TRUE)
}

# Neural networks: the last 48 values as a sequence, and a second input with the
# same period one week earlier and the time of day and week of the origin
nn_input <- function(y, origins) {
  y <- if (is.list(y)) y else rep(list(y), length(origins))
  a <- 2 * pi * time_of_day(origins) / 48
  b <- 2 * pi * day_of_week(origins) / 7
  list(array(t(mapply(function(v, o) v[o - 47:0], y, origins)), c(length(origins), h, 1)),
       cbind(t(mapply(function(v, o) v[o - 336 + seq_len(h)], y, origins)), sin(a), cos(a), sin(b), cos(b)))
}
observed_mse <- function(y_true, y_pred) {
  ok <- keras3::op_logical_not(keras3::op_isnan(y_true))
  e  <- keras3::op_where(ok, y_true - y_pred, keras3::op_zeros_like(y_pred))
  keras3::op_sum(keras3::op_square(e)) /
    keras3::op_maximum(keras3::op_sum(keras3::op_cast(ok, "float32")), 1)
}
build_network <- function(kind) {
  library(keras3)
  sequence <- keras_input(shape = c(h, 1L))
  side     <- keras_input(shape = c(h + 4L))
  if (kind == "MLP") {
    z <- layer_concatenate(list(layer_flatten(sequence), side)) |> layer_dense(128, activation = "relu")
  } else {
    code <- if (kind == "LSTM") layer_lstm(sequence, 64) else {
      s <- sequence
      for (d in c(1, 2, 4, 8, 16))
        s <- layer_conv_1d(s, 32, 3, dilation_rate = d, padding = "causal", activation = "relu")
      layer_cropping_1d(s, cropping = c(h - 1L, 0L)) |> layer_flatten()
    }
    z <- layer_concatenate(list(code, side))
  }
  m <- keras_model(list(sequence, side), z |> layer_dense(64, activation = "relu") |> layer_dense(h))
  m |> compile(optimizer = optimizer_adam(2e-3), loss = observed_mse)
  m
}
# Forecasts of one network, on the scale of `history`. `center` and `scale`
# standardize the data.
forecast_network <- function(kind, history, observed, at_origin, center, scale, seed) {
  keras3::clear_session()
  keras3::set_random_seed(seed)
  std <- function(v) (v - center) / scale
  m <- build_network(kind)
  m |> keras3::fit(nn_input(std(history), train), std(targets(history, train)), epochs = 20,
                   batch_size = 256, verbose = 0,
                   validation_data = list(nn_input(std(history), valid), std(targets(observed, valid))),
                   callbacks = list(keras3::callback_early_stopping(patience = 3, restore_best_weights = TRUE)))
  predict(m, nn_input(lapply(at_origin, std), test), verbose = 0) * scale + center
}

# All forecasts for one pollutant and one imputation. The history is imputed
# from the values before the test period, and again at every test origin from
# the values up to the origin.
run <- function(pollutant, imputation) {
  impute <- function(v) if (imputation == "Seas-AR") na_dsdi(v, period, c(14, 16))
                        else impute_series(v, imputation, period)
  x         <- series("SUF 1", pollutant)
  observed  <- x[seq_len(test_from)]
  history   <- impute(observed)
  at_origin <- lapply(test, function(o) impute(x[seq_len(o)]))
  fc <- list()
  fc[["Seasonal naive"]] <- t(mapply(function(v, o) v[o - 336 + seq_len(h)], at_origin, test))
  b <- tsr_fit(history)
  fc[["TSR"]] <- t(sapply(test, function(o) tsr_predict(b, o + seq_len(h))))
  if ("LightGBM" %in% models) fc[["LightGBM"]] <- forecast_lightgbm(history, observed, at_origin)

  past  <- seq_len(304L * 48L)
  level <- function(v) tsr_predict(b, seq_along(v))
  rest  <- history - level(history)
  one <- function(model, seed) {
    if (model != "TSR-LSTM")
      return(forecast_network(model, history, observed, at_origin, mean(history[past]), sd(history[past]), seed))
    fc[["TSR"]] + forecast_network("LSTM", rest, observed - level(observed),
                                   lapply(at_origin, function(v) v - level(v)), 0, sd(rest[past]), seed)
  }
  truth <- targets(x, test)
  score <- list()
  for (model in intersect(models, c("MLP", "LSTM", "TCN", "TSR-LSTM"))) {
    each <- lapply(seeds, one, model = model)
    fc[[model]] <- Reduce(`+`, each) / length(each)
    score[[model]] <- sapply(each, function(p) sqrt(mean((pmax(p, 0) - truth)^2, na.rm = TRUE)))
  }
  out <- do.call(rbind, lapply(names(fc), function(m)
    data.frame(pollutant = pollutant, model = m, imputation = imputation, origin = rep(test, each = h),
               h = seq_len(h), y = as.vector(t(truth)), forecast = pmax(as.vector(t(fc[[m]])), 0))))
  list(forecasts = out, seeds = score)
}

dir.create("forecasts", showWarnings = FALSE)
results <- list()
for (p in pollutants) for (i in imputations) {
  file <- file.path("forecasts", sprintf("%s_%s.rds", p, i))
  if (!file.exists(file)) saveRDS(run(p, i), file)
  results[[paste(p, i)]] <- readRDS(file)
}

surabaya_forecasts <- do.call(rbind, lapply(results, function(r)
  do.call(rbind, lapply(split(r$forecasts, r$forecasts$model), function(d) {
    e <- (d$forecast - d$y)[!is.na(d$y)]
    s <- r$seeds[[d$model[1]]]
    cbind(d[1, c("pollutant", "model", "imputation")], n = length(e), rmse = sqrt(mean(e^2)),
          mae = mean(abs(e)), seed_sd = if (is.null(s)) NA_real_ else sd(s))
  }))))

all_forecasts <- do.call(rbind, lapply(results, `[[`, "forecasts"))
pairs <- expand.grid(competitor = setdiff(imputations, "Seas-AR"), model = unique(all_forecasts$model),
                     pollutant = pollutants, stringsAsFactors = FALSE)[3:1]
surabaya_forecast_tests <- cbind(pairs, do.call(rbind, lapply(seq_len(nrow(pairs)), function(k) {
  d  <- subset(all_forecasts, pollutant == pairs$pollutant[k] & model == pairs$model[k] & !is.na(y))
  e  <- split(d$forecast - d$y, d$imputation)
  dm <- forecast::dm.test(e[["Seas-AR"]], e[[pairs$competitor[k]]], h = h, varestimator = "acf")
  data.frame(statistic = unname(dm$statistic), p.value = dm$p.value)
})))

in_order <- function(d) {
  d$pollutant <- factor(d$pollutant, pollutants)
  d$model     <- factor(d$model, models)
  for (v in intersect(c("imputation", "competitor"), names(d))) d[[v]] <- factor(d[[v]], intersect(imputations, d[[v]]))
  d <- d[do.call(order, unname(as.list(d[1:3]))), ]
  rownames(d) <- NULL
  d
}
surabaya_forecasts      <- in_order(surabaya_forecasts)
surabaya_forecast_tests <- in_order(surabaya_forecast_tests)
save(surabaya_forecasts, file = "data/surabaya_forecasts.rda", compress = "xz")
save(surabaya_forecast_tests, file = "data/surabaya_forecast_tests.rda", compress = "xz")
