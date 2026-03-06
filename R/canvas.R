#' Create a canvas
#'
#' A canvas is a rectangular region of space with a coordinate reference
#' system. It carries no opinions about whether the extent is geographically
#' valid — it is a frame for a map, not a database record.
#'
#' Accepts a wide range of input kinds:
#' - A place name string: `"Tasmania"`, `"Heard Island"`
#' - A numeric bbox vector: `c(xmin, xmax, ymin, ymax)`
#' - A numeric point vector: `c(lon, lat)` — returns a zero-extent canvas
#' - An MGRS code: `"55GBV"`
#' - A Sentinel-2 scene ID or S3/STAC path containing an MGRS tile
#' - A Google Maps or OpenStreetMap URL containing coordinates
#' - A DMS string: `"46.1672°S 168.3407°E"`
#'
#' No coordinate checking is performed. A canvas at longitude 185 is valid.
#' Your data pipeline handles what happens at the edges.
#'
#' @param x input — see Details for accepted kinds
#' @param crs coordinate reference system, any string accepted by your
#'   downstream tools. Defaults to `"OGC:CRS84"` (lon/lat WGS84).
#'
#' @return a `canvas` object
#' @export
#'
#' @examples
#' canvas(c(143.8, 148.9, -43.6, -39.6))
#' canvas(c(147.3, -42.9))
#' canvas("55GBV")
#' \dontrun{
#' canvas("Tasmania")  # requires location package
#' canvas("https://maps.google.com/?q=-42.8826,147.3257")
#' }
canvas <- function(x, crs = "OGC:CRS84") {
  UseMethod("canvas")
}

#' @export
canvas.canvas <- function(x, crs = "OGC:CRS84") {
  x  # already a canvas, return as-is
}

#' @export
canvas.numeric <- function(x, crs = "OGC:CRS84") {
  if (length(x) == 2L) {
    ## point input — zero-extent canvas at this location
    .canvas_new(
      bbox  = c(x[1L], x[1L], x[2L], x[2L]),
      crs   = crs,
      seed  = list(kind = "point", value = x)
    )
  } else if (length(x) == 4L) {
    .canvas_new(
      bbox  = x,
      crs   = crs,
      seed  = list(kind = "bbox", value = x)
    )
  } else {
    stop("numeric input must be length 2 (point) or 4 (bbox xmin,xmax,ymin,ymax)",
         call. = FALSE)
  }
}

#' @export
canvas.character <- function(x, crs = "OGC:CRS84") {
  x <- x[1L]

  ## --- try each parser in order, cheapest first ---

  ## 1. MGRS code
  mgrs <- .parse_mgrs(x)
  if (!is.null(mgrs)) {
    return(.canvas_new(bbox = mgrs$bbox, crs = "OGC:CRS84",
                       seed = list(kind = "mgrs", value = x,
                                   mgrs = mgrs$code)))
  }

  ## 2. Sentinel-2 scene ID or path
  s2 <- .parse_s2(x)
  if (!is.null(s2)) {
    return(.canvas_new(bbox = s2$bbox, crs = "OGC:CRS84",
                       seed = list(kind = "s2", value = x,
                                   mgrs = s2$mgrs)))
  }

  ## 3. Google Maps / OSM URL with embedded coordinates
  url_coords <- .parse_url_coords(x)
  if (!is.null(url_coords)) {
    return(canvas(url_coords, crs = crs))
  }

  ## 4. DMS / decimal degree string
  dms <- .parse_dms(x)
  if (!is.null(dms)) {
    return(canvas(dms, crs = crs))
  }

  ## 5. Place name — requires location package
  if (!requireNamespace("location", quietly = TRUE)) {
    stop(
      "Cannot resolve '", x, "' without the 'location' package.\n",
      "Install with: pak::pak(\"hypertidy/location\")",
      call. = FALSE
    )
  }
  result <- tryCatch(location::loc(x), error = function(e) NULL)
  if (is.null(result) || is.na(result$lon)) {
    stop("Could not resolve '", x, "' to a location.", call. = FALSE)
  }
  ## use Nominatim boundingbox if available (full=TRUE), else point
  bbox <- c(result$lon[1L], result$lon[1L], result$lat[1L], result$lat[1L])
  .canvas_new(
    bbox = bbox,
    crs  = "OGC:CRS84",
    seed = list(kind = "place", value = x,
                name = result$name[1L], point = c(result$lon[1L], result$lat[1L]))
  )
}

## ---------------------------------------------------------------------------
## Internal constructor

.canvas_new <- function(bbox, crs, seed, chain = list()) {
  names(bbox) <- c("xmin", "xmax", "ymin", "ymax")
  structure(
    list(
      bbox  = bbox,
      crs   = crs,
      seed  = seed,
      chain = chain
    ),
    class = "canvas"
  )
}
