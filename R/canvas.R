#' Create a canvas
#'
#' A canvas is a rectangular region of space with a coordinate reference
#' system. It carries no opinions about whether the extent is geographically
#' valid — it is a frame for a map, not a database record.
#'
#' Accepts a wide range of input kinds:
#' - A numeric bbox vector: `c(xmin, xmax, ymin, ymax)`
#' - A numeric point vector: `c(lon, lat)` — zero-extent canvas
#' - An MGRS code: `"55GBV"` (requires `mgrsrev`)
#' - A Sentinel-2 scene ID or S3/STAC path (requires `mgrsrev`)
#' - A Google Maps URL: `@lat,lon,{dist}m` yields a bbox; zoom-only yields a point
#' - An OSM URL with `#map=zoom/lat/lon`
#' - A DMS or decimal degree string: `"46.1672°S 168.3407°E"`
#' - A place name: `"Tasmania"` (requires `hypertidy/location`)
#'
#' No coordinate checking is performed. A canvas at longitude 185 is valid.
#'
#' @param x input — see Details for accepted kinds
#' @param crs coordinate reference system string. Defaults to `"OGC:CRS84"`.
#'   Ignored for MGRS and S2 inputs which carry their own UTM CRS.
#'
#' @return a `canvas` object
#' @export
#'
#' @examples
#' canvas(c(143.8, 148.9, -43.6, -39.6))
#' canvas(c(147.3, -42.9))
#' canvas("https://www.google.com/maps/@-53.0758606,73.1852975,87976m")
#' canvas("https://www.google.com/maps/@-42.8826,147.3257,14z")
#' canvas("42.8826S, 147.3257E")
#' \dontrun{
#' canvas("55GBV")           # requires mgrsrev
#' canvas("Tasmania")        # requires location
#' }
canvas <- function(x, crs = "OGC:CRS84") {
  UseMethod("canvas")
}

#' @export
canvas.canvas <- function(x, crs = "OGC:CRS84") x

#' @export
canvas.numeric <- function(x, crs = "OGC:CRS84") {
  if (length(x) == 2L) {
    .canvas_new(
      bbox = c(x[1L], x[1L], x[2L], x[2L]),
      crs  = crs,
      seed = list(kind = "point", value = x)
    )
  } else if (length(x) == 4L) {
    .canvas_new(
      bbox = x,
      crs  = crs,
      seed = list(kind = "bbox", value = x)
    )
  } else {
    stop("numeric input must be length 2 (point) or 4 (bbox xmin,xmax,ymin,ymax)",
         call. = FALSE)
  }
}

#' @export
canvas.character <- function(x, crs = "OGC:CRS84") {
  x <- x[1L]

  ## 1. MGRS code — exact UTM bbox, carries its own CRS
  mgrs <- .parse_mgrs(x)
  if (!is.null(mgrs)) {
    return(.canvas_new(bbox = mgrs$bbox, crs = mgrs$crs,
                       seed = list(kind = "mgrs", value = x, mgrs = mgrs$code)))
  }

  ## 2. Sentinel-2 scene ID or S3/STAC path — UTM bbox from MGRS tile
  s2 <- .parse_s2(x)
  if (!is.null(s2)) {
    return(.canvas_new(bbox = s2$bbox, crs = s2$crs,
                       seed = list(kind = "s2", value = x, mgrs = s2$mgrs)))
  }

  ## 3. URL with embedded coordinates (Google Maps, OSM)
  url <- .parse_url_coords(x)
  if (!is.null(url)) {
    if (!is.null(url$bbox)) {
      ## richer form: @lat,lon,{dist}m — we have an actual extent
      return(.canvas_new(
        bbox = url$bbox,
        crs  = crs,
        seed = list(kind = "url", value = x,
                    point = url$point, dist_m = url$dist_m)
      ))
    } else {
      ## point-only form: @lat,lon,zoom or ?q=lat,lon
      return(.canvas_new(
        bbox = c(url$point[1L], url$point[1L], url$point[2L], url$point[2L]),
        crs  = crs,
        seed = list(kind = "url", value = x, point = url$point)
      ))
    }
  }

  ## 4. DMS / decimal degree string
  dms <- .parse_dms(x)
  if (!is.null(dms)) {
    return(.canvas_new(
      bbox = c(dms[1L], dms[1L], dms[2L], dms[2L]),
      crs  = crs,
      seed = list(kind = "dms", value = x, point = dms)
    ))
  }

  ## 5. Place name — requires location package
  if (!requireNamespace("location", quietly = TRUE)) {
    stop("Cannot resolve '", x, "' without the 'location' package.\n",
         "Install with: pak::pak(\"hypertidy/location\")", call. = FALSE)
  }
  result <- tryCatch(location::loc(x), error = function(e) NULL)
  if (is.null(result) || is.na(result$lon)) {
    stop("Could not resolve '", x, "' to a location.", call. = FALSE)
  }
  .canvas_new(
    bbox = c(result$lon[1L], result$lon[1L], result$lat[1L], result$lat[1L]),
    crs  = "OGC:CRS84",
    seed = list(kind = "place", value = x,
                name = result$name[1L],
                point = c(result$lon[1L], result$lat[1L]))
  )
}

## Internal constructor ---------------------------------------------------

.canvas_new <- function(bbox, crs, seed, chain = list()) {
  names(bbox) <- c("xmin", "xmax", "ymin", "ymax")
  structure(
    list(bbox = bbox, crs = crs, seed = seed, chain = chain),
    class = "canvas"
  )
}
