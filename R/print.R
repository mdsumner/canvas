## Print method -----------------------------------------------------------

#' @export
print.canvas <- function(x, ...) {
  seed <- x$seed

  ## header — name or input kind
  header <- switch(seed$kind,
    place = seed$name,
    mgrs  = paste0("MGRS tile ", seed$mgrs),
    s2    = paste0("Sentinel-2 tile ", seed$mgrs),
    bbox  = "bbox",
    point = "point",
    seed$value
  )
  cat(header, "\n")

  ## seed details
  cat(sprintf("  input : %s\n", .fmt_seed(seed)))

  ## current bbox
  bb <- x$bbox
  cat(sprintf("  bbox  : %.4f, %.4f, %.4f, %.4f  (xmin, xmax, ymin, ymax)\n",
              bb["xmin"], bb["xmax"], bb["ymin"], bb["ymax"]))
  cat(sprintf("  size  : %.4f x %.4f  (native coords)\n",
              diff(bb[c("xmin", "xmax")]), diff(bb[c("ymin", "ymax")])))
  cat(sprintf("  CRS   : %s\n", x$crs))

  ## provenance chain
  if (length(x$chain) > 0L) {
    cat("  ops   :")
    for (op in x$chain) {
      cat(sprintf(" %s", .fmt_op(op)))
    }
    cat("\n")
  }

  invisible(x)
}

.fmt_seed <- function(seed) {
  switch(seed$kind,
    place = sprintf("name \"%s\"", seed$value),
    mgrs  = sprintf("MGRS \"%s\"", seed$value),
    s2    = sprintf("S2 path \"%s\"", seed$value),
    bbox  = sprintf("bbox(%s)", paste(round(seed$value, 4), collapse = ", ")),
    point = sprintf("point(%s, %s)", round(seed$value[1], 4), round(seed$value[2], 4)),
    sprintf("\"%s\"", seed$value)
  )
}

.fmt_op <- function(op) {
  switch(op$op,
    buffer = sprintf("buffer(dx=%.4g, dy=%.4g)", op$dx, op$dy),
    widen  = sprintf("widen(fx=%.4g, fy=%.4g)", op$fx, op$fy),
    aspect = sprintf("aspect(%.4g)", op$ratio),
    snap   = sprintf("snap(%.4g)", op$res),
    op$op
  )
}

## Extractors --------------------------------------------------------------

#' Extract the bbox as a plain numeric vector
#'
#' @param x a `canvas` object
#' @return named numeric vector: `xmin, xmax, ymin, ymax`
#' @export
#' @examples
#' as_bbox(canvas(c(143.8, 148.9, -43.6, -39.6)))
as_bbox <- function(x) {
  stopifnot(inherits(x, "canvas"))
  x$bbox
}

#' Extract the centre point as a plain numeric vector
#'
#' @param x a `canvas` object
#' @return named numeric vector: `x, y`
#' @export
#' @examples
#' as_point(canvas(c(143.8, 148.9, -43.6, -39.6)))
as_point <- function(x) {
  stopifnot(inherits(x, "canvas"))
  c(x = mean(x$bbox[c("xmin", "xmax")]),
    y = mean(x$bbox[c("ymin", "ymax")]))
}

#' Extract the CRS
#'
#' @param x a `canvas` object
#' @return character string
#' @export
as_crs <- function(x) {
  stopifnot(inherits(x, "canvas"))
  x$crs
}

#' @export
as.numeric.canvas <- function(x, ...) {
  unname(x$bbox)
}
