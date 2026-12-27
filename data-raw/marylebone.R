# Hourly NO2 and O3 at Marylebone Road, London, in 2002 and 2003, from the
# example data of the package openair (MIT license).
url <- "https://raw.githubusercontent.com/openair-project/openair/main/data/mydata.rda"
file <- tempfile(fileext = ".rda")
download.file(url, file, mode = "wb")
load(file)

year <- as.integer(format(mydata$date, "%Y", tz = "UTC"))
marylebone <- as.data.frame(mydata[year %in% 2002:2003, c("date", "no2", "o3")])
names(marylebone)[1] <- "time"
attr(marylebone$time, "tzone") <- "UTC"
rownames(marylebone) <- NULL
stopifnot(nrow(marylebone) == 17520, all(diff(as.numeric(marylebone$time)) == 3600))
save(marylebone, file = "data/marylebone.rda", compress = "xz")
