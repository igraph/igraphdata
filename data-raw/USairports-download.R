# Download the BTS files used for USairports into data-raw/downloads/,
# and check the existing edges against BTS flight data.
# Run from the package root: Rscript data-raw/USairports-download.R
# Then run the "US airport network" section of inst/getdata.R.

library(igraph)

dir <- file.path("data-raw", "downloads")
dir.create(dir, showWarnings = FALSE, recursive = TRUE)

# The BTS servers often refuse scripted downloads (HTTP 403).
# In that case, download the file in a browser and save it under `dest`.
download_or_explain <- function(url, dest) {
  if (file.exists(dest)) return(invisible())
  ok <- tryCatch(
    download.file(url, dest, mode = "wb") == 0,
    error = function(e) FALSE,
    warning = function(w) FALSE
  )
  if (!ok) {
    unlink(dest)
    stop(
      "\nCould not download a file. Please download it by hand:\n",
      "  1. Open this link in a browser:\n       ", url, "\n",
      "  2. Save the zip, without unzipping it, as\n       ",
      normalizePath(dest, mustWork = FALSE), "\n",
      "  3. Run this script again.\n",
      call. = FALSE
    )
  }
}

## 1. Airport coordinates ---------------------------------------------------
## BTS Master Coordinate table, from the archived BTS Aviation Support Tables
## (2021-12-07) at https://rosap.ntl.bts.gov/view/dot/58890
## It keeps the history of each airport code, so it covers 2010.

coord_file <- file.path(dir, "Av_Supp_T_MASTER_CORD_20211207.csv")
if (!file.exists(coord_file)) {
  zip <- file.path(dir, "dot_58890_DS2.zip")
  download_or_explain("https://rosap.ntl.bts.gov/view/dot/58890/dot_58890_DS2.zip", zip)
  inside <- grep("MASTER_CORD.*\\.csv$", unzip(zip, list = TRUE)$Name, value = TRUE)
  unzip(zip, files = inside, exdir = dir, junkpaths = TRUE)
  unlink(zip)
}

## 2. Flight data, 2010 -----------------------------------------------------
## BTS Data Bank 28DS (T-100 domestic segments), the "December 2010" file,
## which covers January-December 2010. Listed at
## https://www.bts.gov/browse-statistical-products-and-data/bts-publications/data-bank-28ds-t-100-domestic-segment-data
## It only contains U.S. carriers.

db28_url <- "https://www.bts.gov/sites/bts.dot.gov/files/docs/airline-data/domestic-segments/DD.DB28DS.WAC.201001.201012.REL01.02MAR2011.zip"
db28_zip <- file.path(dir, basename(db28_url))
download_or_explain(db28_url, db28_zip)

## 3. Check the existing edges against the flight data ----------------------
## The file has no header; the columns used here are
## V2 month, V3 origin, V7 destination, V14 distance, V16 + V17 aircraft type,
## V19 departures performed, V22 seats, V23 passengers.

db28 <- read.table(
  unz(db28_zip, "dd.db28ds.wac.201001.201012.asc"),
  sep = "|", quote = "", comment.char = "", colClasses = "character"
)
db28 <- db28[db28$V2 == "12" & as.integer(db28$V23) > 0, ]
db28_key <- with(db28, paste(
  V3, V7, as.integer(V14), as.integer(paste0(V16, V17)),
  as.integer(V19), as.integer(V22), as.integer(V23)
))

load("data/USairports.rda")
edges <- as_data_frame(USairports)
edge_key <- with(edges, paste(
  from, to, Distance, Aircraft, Departures, Seats, Passengers
))

found <- edge_key %in% db28_key
message(sum(found), " of ", length(found), " edges (",
        round(100 * mean(found), 1), "%) match the BTS file exactly.")
message("Carriers of the edges that don't match (the BTS file has no foreign carriers):")
print(sort(table(edges$Carrier[!found]), decreasing = TRUE))
