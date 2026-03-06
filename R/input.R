## String input parsers — cheapest first, no network, no GDAL -------------

## MGRS -------------------------------------------------------------------
## Recognise a bare MGRS code and return approximate bbox in lon/lat.
## MGRS codes: 2-digit zone + 1-letter band + 2-letter square + optional digits
## e.g. "55GBV", "55GBV5050", "32UMB"
## Conversion is approximate — sufficient for canvas purposes.

.parse_mgrs <- function(x) {
  pat <- "^([0-9]{1,2})([C-HJ-NP-X])([A-HJ-NP-Z]{2})([0-9]{0,10})$"
  m <- regmatches(x, regexec(pat, trimws(x), ignore.case = FALSE))[[1L]]
  if (length(m) == 0L) return(NULL)

  zone_num  <- as.integer(m[2L])
  band      <- m[3L]
  sq        <- m[4L]
  digits    <- m[5L]

  ## Approximate zone centre longitude
  lon_centre <- (zone_num - 1L) * 6 - 177

  ## Approximate latitude band centre from letter
  bands <- strsplit("CDEFGHJKLMNPQRSTUVWX", "")[[1L]]
  band_idx <- match(toupper(band), bands)
  lat_centre <- -80 + (band_idx - 1L) * 8 + 4

  ## Tile size: 100km ≈ 0.9 degrees lat, varies with lon
  dlat <- 0.45
  dlon <- 0.45 / cos(lat_centre * pi / 180)

  list(
    code = paste0(m[2L], m[3L], m[4L]),
    bbox = c(
      xmin = lon_centre - dlon,
      xmax = lon_centre + dlon,
      ymin = lat_centre - dlat,
      ymax = lat_centre + dlat
    )
  )
}

## Sentinel-2 -------------------------------------------------------------
## Extract MGRS tile from S2 scene IDs, S3 paths, STAC hrefs
## e.g. "S2A_MSIL2A_20230101T000000_N0509_R000_T55GBV_20230101T000000"
##      "s3://sentinel-s2-l2a/tiles/55/G/BV/2023/1/1/0/"
##      ".../T55GBV_..."

.parse_s2 <- function(x) {
  ## S3/path style: tiles/ZZ/L/SQ/
  pat_path <- "tiles/([0-9]{1,2})/([A-Z])/([A-Z]{2})/"
  m <- regmatches(x, regexec(pat_path, x))[[1L]]
  if (length(m) > 0L) {
    mgrs_str <- paste0(m[2L], m[3L], m[4L])
    parsed <- .parse_mgrs(mgrs_str)
    if (!is.null(parsed)) return(list(mgrs = mgrs_str, bbox = parsed$bbox))
  }

  ## Scene ID / STAC style: _T55GBV_ or T55GBV
  pat_scene <- "_T([0-9]{1,2}[A-Z]{3})_|_T([0-9]{1,2}[A-Z]{3})$|^T([0-9]{1,2}[A-Z]{3})"
  m2 <- regmatches(x, regexec(pat_scene, x))[[1L]]
  if (length(m2) > 0L) {
    mgrs_str <- Filter(nzchar, m2[-1L])[1L]
    parsed <- .parse_mgrs(mgrs_str)
    if (!is.null(parsed)) return(list(mgrs = mgrs_str, bbox = parsed$bbox))
  }

  NULL
}

## URL coordinates --------------------------------------------------------
## Google Maps: ?q=LAT,LON or @LAT,LON,ZOOMz
## OSM:         #map=ZOOM/LAT/LON

.parse_url_coords <- function(x) {
  ## Google Maps @lat,lon,zoom
  m <- regmatches(x, regexec("@(-?[0-9]+\\.?[0-9]*),(-?[0-9]+\\.?[0-9]*)", x))[[1L]]
  if (length(m) == 3L) return(c(as.numeric(m[3L]), as.numeric(m[2L])))  # lon, lat

  ## Google Maps ?q=lat,lon
  m <- regmatches(x, regexec("[?&]q=(-?[0-9]+\\.?[0-9]*),(-?[0-9]+\\.?[0-9]*)", x))[[1L]]
  if (length(m) == 3L) return(c(as.numeric(m[3L]), as.numeric(m[2L])))

  ## OSM #map=zoom/lat/lon
  m <- regmatches(x, regexec("#map=[0-9]+/(-?[0-9]+\\.?[0-9]*)/(-?[0-9]+\\.?[0-9]*)", x))[[1L]]
  if (length(m) == 3L) return(c(as.numeric(m[3L]), as.numeric(m[2L])))

  NULL
}

## DMS strings ------------------------------------------------------------
## "46.1672°S 168.3407°E", "-42.8826, 147.3257", "42°53'S 147°19'E"

.parse_dms <- function(x) {
  ## Simple signed decimal with degree symbol or plain comma-separated
  pat <- "(-?[0-9]+\\.?[0-9]*)\\s*[°]?\\s*([NSns])?[,\\s]+(-?[0-9]+\\.?[0-9]*)\\s*[°]?\\s*([EWew])?"
  m <- regmatches(x, regexec(pat, trimws(x)))[[1L]]
  if (length(m) < 3L) return(NULL)

  lat <- as.numeric(m[2L]) * if (toupper(m[3L]) == "S") -1 else 1
  lon <- as.numeric(m[4L]) * if (toupper(m[5L]) == "W") -1 else 1

  if (is.na(lat) || is.na(lon)) return(NULL)
  c(lon, lat)
}
