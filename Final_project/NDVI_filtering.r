library(terra)
### Read RGB class rasters written by Image_processing.py.
### Band 1 = red (other), band 2 = green (vegetation), band 3 = blue (water).
class_dir <- "Final_project"
class_files <- sort(list.files(
  class_dir,
  pattern = "^NDVI_classes_[0-9]{4}\\.tif$",
  full.names = TRUE
))

if (length(class_files) == 0) {
  stop("No NDVI_classes_YYYY.tif files found in ", class_dir)
}

count_pixels <- function(mask) {
  as.numeric(terra::global(mask, fun = "sum", na.rm = TRUE)[1, 1])
}

summarize_class_raster <- function(path) {
  classes <- terra::rast(path)
  if (terra::nlyr(classes) != 3) {
    stop("Expected a 3-band RGB class raster: ", path)
  }

  red <- classes[[1]] == 255
  green <- classes[[2]] == 255
  blue <- classes[[3]] == 255

  red_pixels <- count_pixels(red)
  green_pixels <- count_pixels(green)
  blue_pixels <- count_pixels(blue)
  classified_pixels <- count_pixels(red | green | blue)

  if (!is.finite(classified_pixels) || classified_pixels == 0) {
    stop("No classified pixels found in ", path)
  }

  data.frame(
    image = basename(path),
    red_pixels = red_pixels,
    green_pixels = green_pixels,
    blue_pixels = blue_pixels,
    classified_pixels = classified_pixels,
    vegetation_extent_percent = 100 * green_pixels / classified_pixels
  )
}

vegetation_extent_summary <- do.call(
  rbind,
  lapply(class_files, summarize_class_raster)
)
rownames(vegetation_extent_summary) <- NULL
vegetation_extent_summary$vegetation_extent_percent <- round(
  vegetation_extent_summary$vegetation_extent_percent,
  2
)

print(vegetation_extent_summary)