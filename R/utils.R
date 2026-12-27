# The series as a plain numeric vector. NaN counts as missing.
.series <- function(x, name = "x") {
  if (is.data.frame(x) || (is.matrix(x) && ncol(x) > 1))
    stop(sprintf("`%s` must be a single series.", name), call. = FALSE)
  if (!is.numeric(x)) stop(sprintf("`%s` must be numeric.", name), call. = FALSE)
  v <- as.numeric(x)
  v[is.nan(v)] <- NA
  if (any(is.infinite(v))) stop(sprintf("`%s` has infinite values.", name), call. = FALSE)
  if (all(is.na(v))) stop(sprintf("`%s` has no observed values.", name), call. = FALSE)
  v
}

# Observations per day and per week, taken from an msts object if not given.
.period <- function(period, x = NULL) {
  if (is.null(period)) period <- attr(x, "msts")
  if (is.null(period))
    stop("`period` is needed: the number of observations per day and per week, ",
         "for example c(24, 168) for hourly data.", call. = FALSE)
  ok <- is.numeric(period) && length(period) == 2 && !anyNA(period) &&
    all(period == round(period)) && period[1] >= 2 && period[2] > period[1] &&
    period[2] %% period[1] == 0
  if (!ok)
    stop("`period` must be two whole numbers, the second a multiple of the first, ",
         "for example c(24, 168).", call. = FALSE)
  as.integer(period)
}

.number <- function(x, name, min = -Inf, max = Inf) {
  if (!is.numeric(x) || length(x) != 1 || is.na(x) || x < min || x > max)
    stop(sprintf("`%s` must be a number%s.", name,
                 if (is.finite(min) && is.finite(max)) sprintf(" from %g to %g", min, max)
                 else if (is.finite(min)) sprintf(" of at least %g", min) else ""), call. = FALSE)
  x
}

.flag <- function(x, name) {
  if (!is.logical(x) || length(x) != 1 || is.na(x))
    stop(sprintf("`%s` must be TRUE or FALSE.", name), call. = FALSE)
  x
}

# A list of series from a vector, matrix, data frame or list
.series_list <- function(x) {
  if (is.matrix(x)) x <- as.data.frame(x)
  if (!is.list(x)) x <- list(x)
  if (is.null(names(x))) names(x) <- paste0("series", seq_along(x))
  Map(.series, x, names(x))
}

# Evaluates `code` with a fixed seed and restores the state of the generator
.with_seed <- function(seed, code) {
  if (is.null(seed)) return(code)
  old <- get0(".Random.seed", globalenv(), inherits = FALSE)
  on.exit(if (is.null(old)) rm(".Random.seed", envir = globalenv())
          else assign(".Random.seed", old, globalenv()))
  set.seed(seed)
  code
}
