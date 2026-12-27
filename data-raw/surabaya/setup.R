# Data of the Surabaya case study.
#
# The half-hourly records of the monitoring stations are not part of the
# repository. The scripts in this folder expect them in a CSV file with the
# columns J (half-hour of the day), Hari (day of the week, 1 = Monday) and one
# column per station and pollutant, "SUF 1 PM10" to "SUF 7 O3":
#   DSDI_SURABAYA=/path/to/aqms_surabaya_2018.csv Rscript data-raw/surabaya/1-bandwidth.R
library(dsdi)

period     <- c(48, 336)
stations   <- c("SUF 1", "SUF 6", "SUF 7")
pollutants <- c("PM10", "NO2", "SO2", "CO", "O3")

aqms <- read.csv(Sys.getenv("DSDI_SURABAYA", "aqms_surabaya_2018.csv"), check.names = FALSE)
names(aqms) <- gsub("_", " ", names(aqms))
stopifnot(nrow(aqms) == 16992, aqms$J == rep_len(1:48, 16992),
          aqms$Hari == rep_len(rep(1:7, each = 48), 16992))
time <- seq(as.POSIXct("2018-01-01 00:30", tz = "UTC"), by = "30 min", length.out = nrow(aqms))
series <- function(station, pollutant) as.numeric(aqms[[paste(station, pollutant)]])
