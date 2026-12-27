# The vignettes are computed beforehand: some of the comparisons take minutes,
# and the two on Surabaya need records that are not part of the package.
#
#   *.Rmd.orig   the vignettes; edit these files
#   *.Rmd        the same with results and figures (*.png); do not edit
#
# Install the package and run this script from its root folder:
#   Rscript vignettes/precompile.R                  # all vignettes
#   Rscript vignettes/precompile.R dsdi method      # some of them
# For the vignettes on Surabaya set DSDI_SURABAYA to the path of the data file (see
# data-raw/surabaya/setup.R) and DSDI_FORECASTS to the full path of the folder
# "forecasts" that data-raw/surabaya/3-forecasts.R creates.
todo <- commandArgs(TRUE)
if (!length(todo)) todo <- c("dsdi", "method", "surabaya-imputation", "surabaya-forecasts")
setwd("vignettes")
for (v in todo) {
  unlink(Sys.glob(paste0(v, "-fig-*.png")))
  knitr::opts_chunk$set(collapse = TRUE, comment = "#>", error = FALSE, fig.cap = "",
                        fig.path = paste0(v, "-fig-"),
                        fig.width = 7, fig.height = 3.2, dpi = 110, out.width = "100%")
  knitr::knit(paste0(v, ".Rmd.orig"), paste0(v, ".Rmd"), envir = new.env())
  x <- sub("[ \t]+$", "", readLines(paste0(v, ".Rmd")))
  x <- append(x, c("", sprintf("<!-- %s.Rmd is generated from %s.Rmd.orig: edit that file and run precompile.R -->",
                              v, v)), after = which(x == "---")[2])
  writeLines(x, paste0(v, ".Rmd"))
}
