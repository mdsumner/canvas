
<!-- README.md is generated from README.Rmd. Please edit that file -->

# canvas

<!-- badges: start -->

[![R-CMD-check](https://github.com/hypertidy/canvas/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/hypertidy/canvas/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

A canvas is a rectangular region of space with a coordinate reference
system. It has no opinions about whether your extent is geographically
valid.

``` r
pak::pak("hypertidy/canvas")
```

## Usage

``` r
library(canvas)

# from a bbox
canvas(c(143.8, 148.9, -43.6, -39.6))
#> bbox 
#>   input : bbox(143.8, 148.9, -43.6, -39.6)
#>   bbox  : 143.8000, 148.9000, -43.6000, -39.6000  (xmin, xmax, ymin, ymax)
#>   size  : 5.1000 x 4.0000  (native coords)
#>   CRS   : OGC:CRS84
#> Heard Island
#>   input : bbox(143.8, 148.9, -43.6, -39.6)
#>   bbox  : 143.8000, 148.9000, -43.6000, -39.6000  (xmin, xmax, ymin, ymax)
#>   size  : 5.1000 x 4.0000  (native coords)
#>   CRS   : OGC:CRS84

# from an MGRS tile
canvas("55GBV")
#> MGRS tile 55GBV 
#>   input : MGRS "55GBV"
#>   bbox  : 200000.0000, 300000.0000, 5900000.0000, 6000000.0000  (xmin, xmax, ymin, ymax)
#>   size  : 100000.0000 x 100000.0000  (native coords)
#>   CRS   : OGC:CRS84

# from a Sentinel-2 path
canvas("s3://sentinel-s2-l2a/tiles/55/G/BV/2023/1/1/0/")
#> Sentinel-2 tile 55GBV 
#>   input : S2 path "s3://sentinel-s2-l2a/tiles/55/G/BV/2023/1/1/0/"
#>   bbox  : 200000.0000, 300000.0000, 5900000.0000, 6000000.0000  (xmin, xmax, ymin, ymax)
#>   size  : 100000.0000 x 100000.0000  (native coords)
#>   CRS   : OGC:CRS84

# from a Google Maps URL
canvas("https://www.google.com/maps/@-42.8826,147.3257,14z")
#> point 
#>   input : point(147.3257, -42.8826)
#>   bbox  : 147.3257, 147.3257, -42.8826, -42.8826  (xmin, xmax, ymin, ymax)
#>   size  : 0.0000 x 0.0000  (native coords)
#>   CRS   : OGC:CRS84

# from a place name (requires hypertidy/location)
canvas("Heard Island")
#> Heard Island, Heard Island and McDonald Islands, Australia 
#>   input : name "Heard Island"
#>   bbox  : 73.5325, 73.5325, -53.0831, -53.0831  (xmin, xmax, ymin, ymax)
#>   size  : 0.0000 x 0.0000  (native coords)
#>   CRS   : OGC:CRS84

# mutations — pure arithmetic, no checking, no limits
canvas(c(143.8, 148.9, -43.6, -39.6)) |>
  buffer(0.5) |>
  aspect(16/9) |>
  snap(0.25)
#> bbox 
#>   input : bbox(143.8, 148.9, -43.6, -39.6)
#>   bbox  : 141.7500, 151.0000, -44.2500, -39.0000  (xmin, xmax, ymin, ymax)
#>   size  : 9.2500 x 5.2500  (native coords)
#>   CRS   : OGC:CRS84
#>   ops   : buffer(dx=0.5, dy=0.5) aspect(1.778) snap(0.25)

# beyond 180 is fine
canvas(c(178, 179, -10, 10)) |> buffer(5)
#> bbox 
#>   input : bbox(178, 179, -10, 10)
#>   bbox  : 173.0000, 184.0000, -15.0000, 15.0000  (xmin, xmax, ymin, ymax)
#>   size  : 11.0000 x 30.0000  (native coords)
#>   CRS   : OGC:CRS84
#>   ops   : buffer(dx=5, dy=5)
#>   bbox  : 173.0000, 184.0000, -15.0000, 15.0000

# plain numeric output
cv <- canvas(c(143.8, 148.9, -43.6, -39.6))
as_bbox(cv)   # named: xmin xmax ymin ymax
#>  xmin  xmax  ymin  ymax 
#> 143.8 148.9 -43.6 -39.6
as_point(cv)  # centre: x y
#>      x      y 
#> 146.35 -41.60
as.numeric(cv$bbox) # unnamed vector
#> [1] 143.8 148.9 -43.6 -39.6
```

## Philosophy

- A canvas is a *frame*, not a database record
- No coordinate validation — a canvas at longitude 185 is fine
- Your data pipeline handles NAs at the edges
- No geo software dependencies in base (`curl` + `jsonlite` via
  `location` only)
- Plain numeric output — works with terra, vapour, gdalraster, anything

## Related

- [hypertidy/location](https://github.com/hypertidy/location) —
  geocoding via Nominatim
- [hypertidy/place](https://github.com/hypertidy/place) — place name →
  map grid
- [hypertidy/align](https://github.com/hypertidy/align) — pure grid
  specification
