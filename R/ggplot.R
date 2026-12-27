#' Plot an imputation
#'
#' `autoplot()` returns a ggplot2 plot, `plot()` draws it. With
#' `type = "series"` the plot shows the observed values with the imputed values
#' in red and their limits (see [augment()][augment.dsdi]) as a band. With
#' `type = "components"` it shows the transformed series and its components;
#' the imputed parts of the series and of the remainder are red.
#'
#' @param object,x Result of [dsdi()].
#' @param type `"series"` or `"components"`.
#' @param range First and last time to show, on the scale of the argument
#'   `time` of [dsdi()] or, without it, as positions in the series.
#' @param level Coverage of the band, in percent.
#' @param ... `plot()`: arguments passed to `autoplot()`. Otherwise not used.
#' @return A `ggplot` object; `plot()` returns it invisibly.
#' @examples
#' utc <- function(x) as.POSIXct(x, tz = "UTC")
#' no2 <- marylebone[marylebone$time >= utc("2003-01-01"), ]
#' fit <- dsdi(no2$no2, period = c(24, 168), time = no2$time)
#' autoplot(fit, range = utc(c("2003-07-07", "2003-08-25")))
#' autoplot(fit, type = "components", range = utc(c("2003-07-07", "2003-08-25")))
#' @name autoplot.dsdi
#' @importFrom ggplot2 .data
NULL

.red <- "#c0392b"

.theme <- function() {
  ggplot2::theme_minimal() +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   strip.text.y = ggplot2::element_text(angle = 0, hjust = 0))
}

#' @rdname autoplot.dsdi
#' @export
autoplot.dsdi <- function(object, type = c("series", "components"), range = NULL, level = 95, ...) {
  type <- match.arg(type)
  a <- augment(object, level = level)
  if (!is.null(range)) {
    if (length(range) != 2) stop("`range` must have two values.", call. = FALSE)
    a <- a[a$time >= range[1] & a$time <= range[2], ]
    if (!nrow(a)) stop("There are no values in `range`.", call. = FALSE)
  }
  x_label <- if (is.null(object$time)) "Position" else NULL
  if (type == "series") {
    imputed <- .with_neighbors(a$imputed, a$missing)
    d <- data.frame(time = a$time, observed = a$observed, imputed = imputed,
                    lower = a$lower, upper = a$upper)
    band <- if (!all(is.na(d$lower)))
      ggplot2::geom_ribbon(ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
                           fill = .red, alpha = 0.2, na.rm = TRUE)
    return(ggplot2::ggplot(d, ggplot2::aes(x = .data$time)) + band +
      ggplot2::geom_line(ggplot2::aes(y = .data$observed), color = "grey30", linewidth = 0.3,
                         na.rm = TRUE) +
      ggplot2::geom_line(ggplot2::aes(y = .data$imputed), color = .red, linewidth = 0.4,
                         na.rm = TRUE) +
      ggplot2::labs(x = x_label, y = NULL) + .theme())
  }

  parts <- c("trend", "daily", if (object$settings$weekly) "weekly", "remainder")
  total <- a$trend + a$daily + a$weekly + a$remainder
  title <- if (object$settings$transform == "log") "log series" else "series"
  long <- rbind(data.frame(time = a$time, part = title, value = total, missing = a$missing),
                do.call(rbind, lapply(parts, function(p)
                  data.frame(time = a$time, part = p, value = a[[p]],
                             missing = a$missing & p == "remainder"))))
  long$part <- factor(long$part, c(title, parts))
  long$observed <- ifelse(long$missing, NA, long$value)
  long$imputed  <- .with_neighbors(long$value, long$missing)
  ggplot2::ggplot(long, ggplot2::aes(x = .data$time)) +
    ggplot2::geom_line(ggplot2::aes(y = .data$observed), color = "grey30", linewidth = 0.3,
                       na.rm = TRUE) +
    ggplot2::geom_line(ggplot2::aes(y = .data$imputed), color = .red, linewidth = 0.4,
                       na.rm = TRUE) +
    ggplot2::facet_grid(ggplot2::vars(.data$part), scales = "free_y") +
    ggplot2::labs(x = x_label, y = NULL) + .theme()
}

# Keeps the imputed values and the observations next to them, so that the
# lines meet
.with_neighbors <- function(value, missing) {
  n <- length(missing)
  near <- missing | c(missing[-1], FALSE) | c(FALSE, missing[-n])
  ifelse(near, value, NA)
}

#' @rdname autoplot.dsdi
#' @export
plot.dsdi <- function(x, ...) {
  p <- autoplot(x, ...)
  print(p)
  invisible(p)
}

#' Plot the results of a comparison
#'
#' `autoplot()` methods for the results of [tune_bandwidth()] (a heat map of
#' the errors, the smallest in bold) and [rank_methods()] (the average ranks;
#' methods inside the shaded band do not differ from the best one at the 5%
#' level).
#'
#' @param object Result of [tune_bandwidth()] or [rank_methods()].
#' @param ... Not used.
#' @return A `ggplot` object.
#' @examples
#' autoplot(rank_methods(subset(surabaya_accuracy, kind == "method")))
#' @name autoplot-comparisons
NULL

#' @rdname autoplot-comparisons
#' @export
autoplot.dsdi_tuning <- function(object, ...) {
  d <- as.data.frame(object)
  d$best  <- d$nrmse == min(d$nrmse)
  d$label <- sprintf("%.4f", d$nrmse)
  d$dark  <- d$nrmse < mean(range(d$nrmse))
  ggplot2::ggplot(d, ggplot2::aes(factor(.data$week), factor(.data$day), fill = .data$nrmse)) +
    ggplot2::geom_tile(color = "white") +
    ggplot2::geom_text(ggplot2::aes(label = .data$label, color = .data$dark,
                                    fontface = ifelse(.data$best, "bold", "plain")),
                       show.legend = FALSE) +
    ggplot2::scale_color_manual(values = c(`FALSE` = "black", `TRUE` = "white")) +
    ggplot2::scale_fill_distiller(palette = "Blues", direction = -1) +
    ggplot2::scale_y_discrete(limits = rev) +
    ggplot2::labs(x = "Bandwidth of the weekly deviation (weeks)",
                  y = "Bandwidth of the daily profile (days)", fill = "Error") +
    .theme() + ggplot2::theme(panel.grid = ggplot2::element_blank())
}

#' @rdname autoplot-comparisons
#' @export
autoplot.dsdi_ranks <- function(object, ...) {
  r <- object$ranks
  d <- data.frame(method = factor(names(r), rev(names(r))), rank = unname(r))
  ggplot2::ggplot(d, ggplot2::aes(.data$rank, .data$method)) +
    ggplot2::annotate("rect", xmin = min(r), xmax = min(r) + object$critical_difference,
                      ymin = -Inf, ymax = Inf, fill = .red, alpha = 0.1) +
    ggplot2::geom_point() +
    ggplot2::geom_text(ggplot2::aes(label = sprintf("%.2f", .data$rank)), hjust = -0.35, size = 3) +
    ggplot2::scale_x_continuous(limits = c(1, object$k + 0.5), breaks = seq_len(object$k)) +
    ggplot2::labs(x = "Average rank (1 is best)", y = NULL) + .theme()
}
