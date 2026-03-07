test_that("canvas() from numeric bbox works", {
  cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
  expect_s3_class(cv, "canvas")
  expect_equal(cv$bbox["xmin"], c(xmin = 143.8))
  expect_equal(cv$bbox["xmax"], c(xmax = 148.9))
  expect_equal(cv$bbox["ymin"], c(ymin = -43.6))
  expect_equal(cv$bbox["ymax"], c(ymax = -39.6))
  expect_equal(cv$seed$kind, "bbox")
})

test_that("canvas() from point returns zero-extent canvas", {
  cv <- canvas(c(147.3, -42.9))
  expect_equal(cv$bbox["xmin"], c(xmin = 147.3))
  expect_equal(cv$bbox["xmax"], c(xmax = 147.3))
  expect_equal(cv$seed$kind, "point")
})

test_that("canvas() errors on wrong length numeric", {
  expect_error(canvas(c(1, 2, 3)))
})

test_that("canvas() from MGRS code", {
  cv <- canvas("55GBV")
  expect_s3_class(cv, "canvas")
  expect_equal(cv$seed$kind, "mgrs")
  expect_equal(cv$seed$mgrs, "55GBV")
  expect_true(!is.na(cv$bbox["xmin"]))
})

test_that("canvas() from S2 S3 path", {
  cv <- canvas("s3://sentinel-s2-l2a/tiles/55/G/BV/2023/1/1/0/")
  expect_equal(cv$seed$kind, "s2")
  expect_equal(cv$seed$mgrs, "55GBV")
})

test_that("canvas() from S2 scene ID", {
  cv <- canvas("S2A_MSIL2A_20230101T000000_N0509_R000_T55GBV_20230101T000000")
  expect_equal(cv$seed$kind, "s2")
  expect_equal(cv$seed$mgrs, "55GBV")
})

test_that("canvas() from Google Maps @lat,lon URL", {
  cv <- canvas("https://www.google.com/maps/@-42.8826,147.3257,14z")
  expect_s3_class(cv, "canvas")
  expect_equal(cv$bbox["xmin"], c(xmin = 147.3257))
  expect_equal(cv$bbox["ymin"], c(ymin = -42.8826))
})

test_that("canvas() from Google Maps ?q= URL", {
  cv <- canvas("https://maps.google.com/?q=-42.8826,147.3257")
  expect_equal(cv$bbox["xmin"], c(xmin = 147.3257))
})

test_that("canvas() from DMS string", {
  cv <- canvas("42.8826S, 147.3257E")
  expect_equal(cv$bbox["xmin"], c(xmin = 147.3257))
  expect_equal(cv$bbox["ymin"], c(ymin = -42.8826))
})

test_that("canvas() passes through an existing canvas", {
  cv  <- canvas(c(143.8, 148.9, -43.6, -39.6))
  cv2 <- canvas(cv)
  expect_identical(cv, cv2)
})

test_that("buffer() expands symmetrically", {
  cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
  cv2 <- buffer(cv, 0.5)
  expect_equal(cv2$bbox["xmin"], c(xmin = 143.3))
  expect_equal(cv2$bbox["xmax"], c(xmax = 149.4))
  expect_equal(cv2$bbox["ymin"], c(ymin = -44.1))
  expect_equal(cv2$bbox["ymax"], c(ymax = -39.1))
  expect_equal(length(cv2$chain), 1L)
})

test_that("buffer() works asymmetrically", {
  cv <- canvas(c(0, 10, 0, 10))
  cv2 <- buffer(cv, dx = 1, dy = 2)
  expect_equal(unname(cv2$bbox), c(-1, 11, -2, 12))
})

test_that("buffer() beyond 180 is fine — no checking", {
  cv <- canvas(c(178, 179, -10, 10))
  cv2 <- buffer(cv, 5)
  expect_equal(cv2$bbox["xmax"], c(xmax = 184))
})

test_that("widen() expands fractionally", {
  cv <- canvas(c(0, 10, 0, 10))
  cv2 <- widen(cv, 0.1)
  expect_equal(unname(cv2$bbox), c(-1, 11, -1, 11))
})

test_that("aspect() adjusts to target ratio", {
  cv <- canvas(c(0, 10, 0, 10))  # square, ratio 1
  cv2 <- aspect(cv, 2)           # wider
  w <- diff(cv2$bbox[c("xmin", "xmax")])
  h <- diff(cv2$bbox[c("ymin", "ymax")])
  expect_equal(w / h, 2, tolerance = 1e-10)
  ## centre preserved
  expect_equal(mean(cv2$bbox[c("xmin", "xmax")]), 5)
})

test_that("snap() rounds outward to grid", {
  cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
  cv2 <- snap(cv, 0.25)
  expect_equal(unname(cv2$bbox), c(143.75, 149.0, -43.75, -39.5))
})

test_that("as_bbox() returns named numeric", {
  cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
  bb <- as_bbox(cv)
  expect_type(bb, "double")
  expect_named(bb, c("xmin", "xmax", "ymin", "ymax"))
})

test_that("as_point() returns canvas centre", {
  cv <- canvas(c(0, 10, 0, 10))
  pt <- as_point(cv)
  expect_equal(unname(pt), c(5, 5))
})

test_that("as.numeric() returns unnamed bbox", {
  cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
  expect_equal(as.numeric(cv), c(143.8, 148.9, -43.6, -39.6))
})

test_that("chain accumulates operations", {
  cv <- canvas(c(0, 10, 0, 10)) |> buffer(1) |> widen(0.1) |> snap(0.5)
  expect_equal(length(cv$chain), 3L)
  expect_equal(cv$chain[[1L]]$op, "buffer")
  expect_equal(cv$chain[[2L]]$op, "widen")
  expect_equal(cv$chain[[3L]]$op, "snap")
})

test_that("print.canvas() runs without error", {
  cv <- canvas(c(143.8, 148.9, -43.6, -39.6)) |> buffer(0.5) |> snap(0.25)
  expect_output(print(cv))
})

test_that("canvas() from Google Maps @lat,lon,{dist}m yields bbox", {
  cv <- canvas("https://www.google.com/maps/@-53.0758606,73.1852975,87976m")
  expect_s3_class(cv, "canvas")
  expect_equal(cv$seed$kind, "url")
  expect_equal(cv$seed$dist_m, 87976)
  # extent should be non-zero
  expect_gt(diff(cv$bbox[c("xmin", "xmax")]), 0)
  expect_gt(diff(cv$bbox[c("ymin", "ymax")]), 0)
  # centre should be close to input coords
  expect_equal(as_point(cv)[["x"]], 73.1852975, tolerance = 1e-4)
  expect_equal(as_point(cv)[["y"]], -53.0758606, tolerance = 1e-4)
})

test_that("canvas() from Google Maps @lat,lon,zoomz yields point", {
  cv <- canvas("https://www.google.com/maps/@-42.8826,147.3257,14z")
  expect_equal(cv$seed$kind, "url")
  expect_null(cv$seed$dist_m)
  expect_equal(diff(cv$bbox[c("xmin", "xmax")]), 0)  # zero-extent
})

test_that("S2 canvas carries UTM CRS", {
  skip_if_not_installed("mgrsrev")
  cv <- canvas("s3://sentinel-s2-l2a/tiles/55/G/BV/2023/1/1/0/")
  expect_match(cv$crs, "^EPSG:327")  # southern hemisphere UTM
})

test_that("MGRS canvas carries UTM CRS", {
  skip_if_not_installed("mgrsrev")
  cv <- canvas("55GBV")
  expect_match(cv$crs, "^EPSG:327")
})
