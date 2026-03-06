## Mutations — pure arithmetic on native coords, no checking, no limits ----

.record <- function(cv, op, ...) {
  cv$chain <- c(cv$chain, list(list(op = op, ...)))
  cv
}

#' Buffer a canvas
#'
#' Expand the canvas by `d` in all directions (or asymmetrically) in native
#' coordinates. No checking. No limits. A canvas at longitude 185 is fine.
#'
#' @param x a `canvas` object
#' @param d distance to expand on all sides (native coords)
#' @param dx distance to expand in x (overrides `d` for x)
#' @param dy distance to expand in y (overrides `d` for y)
#' @return a `canvas` object
#' @export
#' @examples
#' cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
#' buffer(cv, 0.5)
#' buffer(cv, dx = 1, dy = 0.5)
buffer <- function(x, d = 0, dx = d, dy = d) {
  stopifnot(inherits(x, "canvas"))
  x$bbox["xmin"] <- x$bbox["xmin"] - dx
  x$bbox["xmax"] <- x$bbox["xmax"] + dx
  x$bbox["ymin"] <- x$bbox["ymin"] - dy
  x$bbox["ymax"] <- x$bbox["ymax"] + dy
  .record(x, "buffer", d = d, dx = dx, dy = dy)
}

#' Widen or heighten a canvas by a fractional factor
#'
#' Expands (or contracts) the canvas symmetrically around its centre.
#' `factor = 0.2` adds 20% to each side.
#'
#' @param x a `canvas` object
#' @param factor fractional expansion applied to each side
#' @param fx factor for x (overrides `factor`)
#' @param fy factor for y (overrides `factor`)
#' @return a `canvas` object
#' @export
#' @examples
#' cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
#' widen(cv, 0.1)
widen <- function(x, factor = 0, fx = factor, fy = factor) {
  stopifnot(inherits(x, "canvas"))
  w <- diff(x$bbox[c("xmin", "xmax")])
  h <- diff(x$bbox[c("ymin", "ymax")])
  x$bbox["xmin"] <- x$bbox["xmin"] - w * fx
  x$bbox["xmax"] <- x$bbox["xmax"] + w * fx
  x$bbox["ymin"] <- x$bbox["ymin"] - h * fy
  x$bbox["ymax"] <- x$bbox["ymax"] + h * fy
  .record(x, "widen", factor = factor, fx = fx, fy = fy)
}

#' Set the aspect ratio of a canvas
#'
#' Adjusts width or height to match the desired aspect ratio, expanding
#' around the centre. `ratio` is width/height.
#'
#' @param x a `canvas` object
#' @param ratio desired width/height ratio (e.g. `16/9`)
#' @return a `canvas` object
#' @export
#' @examples
#' cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
#' aspect(cv, 16/9)
aspect <- function(x, ratio) {
  stopifnot(inherits(x, "canvas"))
  cx <- mean(x$bbox[c("xmin", "xmax")])
  cy <- mean(x$bbox[c("ymin", "ymax")])
  w  <- diff(x$bbox[c("xmin", "xmax")])
  h  <- diff(x$bbox[c("ymin", "ymax")])
  current <- w / h
  if (ratio > current) {
    ## widen x to match
    w_new <- h * ratio
    x$bbox["xmin"] <- cx - w_new / 2
    x$bbox["xmax"] <- cx + w_new / 2
  } else {
    ## heighten y to match
    h_new <- w / ratio
    x$bbox["ymin"] <- cy - h_new / 2
    x$bbox["ymax"] <- cy + h_new / 2
  }
  .record(x, "aspect", ratio = ratio)
}

#' Snap a canvas extent to a regular grid
#'
#' Rounds the bbox outward to the nearest multiple of `res` in native coords.
#' Useful for aligning to a dataset's native grid.
#'
#' @param x a `canvas` object
#' @param res grid resolution in native coords
#' @return a `canvas` object
#' @export
#' @examples
#' cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
#' snap(cv, 0.25)
snap <- function(x, res) {
  stopifnot(inherits(x, "canvas"))
  x$bbox["xmin"] <- floor(x$bbox["xmin"]   / res) * res
  x$bbox["xmax"] <- ceiling(x$bbox["xmax"] / res) * res
  x$bbox["ymin"] <- floor(x$bbox["ymin"]   / res) * res
  x$bbox["ymax"] <- ceiling(x$bbox["ymax"] / res) * res
  .record(x, "snap", res = res)
}
