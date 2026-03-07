# canvas (development version)

* Now derive bounding box from google maps url. 


## canvas 0.0.0.9000

* Initial stub.
* `canvas()` constructor accepting numeric bbox, point, MGRS code,
  Sentinel-2 scene ID / S3 path, Google Maps URL, OSM URL, DMS strings,
  and place names (via `hypertidy/location`).
* Mutation operations: `buffer()`, `widen()`, `aspect()`, `snap()`.
  All pure arithmetic on native coords. No checking. No limits.
* Extractors: `as_bbox()`, `as_point()`, `as_crs()`, `as.numeric()`.
* Provenance chain: seed input and mutation history recorded on the object.
* Print method: full markdown-style summary of what's available.
* No geo software dependencies in base. `location` in Suggests only.
