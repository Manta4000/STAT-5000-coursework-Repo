import csv
import cv2
import numpy as np
import rasterio

### Open 2015 - 2024 Salmon Creek imagery
### Load images as datasets and then find the Red and NIR layers in the .tif files.
with rasterio.open("Final_project/FLX_Orthoimagery/m_4207628_se_18_h_20150724.tif") as dataset_2015:
    R1 = dataset_2015.read(1).astype(np.float32)
    G1 = dataset_2015.read(2).astype(np.float32)
    NIR1 = dataset_2015.read(4).astype(np.float32)
    SC_2015 = dataset_2015.read()
    profile_2015 = dataset_2015.profile.copy()

with rasterio.open("Final_project/FLX_Orthoimagery/m_4207628_se_18_1_20171017.tif") as dataset_2017:
    R2 = dataset_2017.read(1).astype(np.float32)
    G2 = dataset_2017.read(2).astype(np.float32)
    NIR2 = dataset_2017.read(4).astype(np.float32)
    SC_2017 = dataset_2017.read()
    profile_2017 = dataset_2017.profile.copy()

with rasterio.open("Final_project/FLX_Orthoimagery/m_4207628_se_18_060_20190918.tif") as dataset_2019:
    R3 = dataset_2019.read(1).astype(np.float32)
    G3 = dataset_2019.read(2).astype(np.float32)
    NIR3 = dataset_2019.read(4).astype(np.float32)
    SC_2019 = dataset_2019.read()
    profile_2019 = dataset_2019.profile.copy()

with rasterio.open("Final_project/FLX_Orthoimagery/m_4207628_se_18_060_20210824.tif") as dataset_2021:
    R4 = dataset_2021.read(1).astype(np.float32)
    G4 = dataset_2021.read(2).astype(np.float32)
    NIR4 = dataset_2021.read(4).astype(np.float32)
    SC_2021 = dataset_2021.read()
    profile_2021 = dataset_2021.profile.copy()

with rasterio.open("Final_project/FLX_Orthoimagery/m_4207628_se_18_060_20241018.tif") as dataset_2024:
    R5 = dataset_2024.read(1).astype(np.float32)
    G5 = dataset_2024.read(2).astype(np.float32)
    NIR5 = dataset_2024.read(4).astype(np.float32)
    SC_2024 = dataset_2024.read()
    profile_2024 = dataset_2024.profile.copy()

### Set the NoData values to 0 for each dataset
R1[R1 == dataset_2015.nodata] = 0
G1[G1 == dataset_2015.nodata] = 0
R2[R2 == dataset_2017.nodata] = 0
G2[G2 == dataset_2017.nodata] = 0
R3[R3 == dataset_2019.nodata] = 0
G3[G3 == dataset_2019.nodata] = 0
R4[R4 == dataset_2021.nodata] = 0
G4[G4 == dataset_2021.nodata] = 0
R5[R5 == dataset_2024.nodata] = 0
G5[G5 == dataset_2024.nodata] = 0

### Set bincolor to 0 for each dataset
NIR1[NIR1 == dataset_2015.nodata] = 0
NIR2[NIR2 == dataset_2017.nodata] = 0
NIR3[NIR3 == dataset_2019.nodata] = 0
NIR4[NIR4 == dataset_2021.nodata] = 0
NIR5[NIR5 == dataset_2024.nodata] = 0

### Convert datasets to images for display
img_2015 = cv2.merge([SC_2015[2], SC_2015[1], SC_2015[0]])
img_2017 = cv2.merge([SC_2017[2], SC_2017[1], SC_2017[0]])
img_2019 = cv2.merge([SC_2019[2], SC_2019[1], SC_2019[0]])
img_2021 = cv2.merge([SC_2021[2], SC_2021[1], SC_2021[0]])
img_2024 = cv2.merge([SC_2024[2], SC_2024[1], SC_2024[0]])

### Apply a warm sunlight tone to the BGR display images without changing analysis bands
sunlight_matrix = np.array(
    [[0.90, 0.0, 0.0, 0.0],
     [0.0, 1.0, 0.0, 0.0],
     [0.0, 0.0, 1.10, 0.0]],
    dtype=np.float32,
)
img_2015 = cv2.transform(img_2015, sunlight_matrix)
img_2017 = cv2.transform(img_2017, sunlight_matrix)
img_2019 = cv2.transform(img_2019, sunlight_matrix)
img_2021 = cv2.transform(img_2021, sunlight_matrix)
img_2024 = cv2.transform(img_2024, sunlight_matrix)

### Calculating NDVI for each year using the formula: NDVI = (NIR - Red) / (NIR + Red)

NDVI_2015 = (NIR1 - R1) / (NIR1 + R1)
NDVI_2017 = (NIR2 - R2) / (NIR2 + R2)
NDVI_2019 = (NIR3 - R3) / (NIR3 + R3)
NDVI_2021 = (NIR4 - R4) / (NIR4 + R4)
NDVI_2024 = (NIR5 - R5) / (NIR5 + R5)

### Calculating NDWI for each year using the formula: NDWI = (Green - NIR) / (Green + NIR)
WATER_PERCENTILE = 70
VEGETATION_PERCENTILE = 45

ndvi_rasters = {
    2015: NDVI_2015,
    2017: NDVI_2017,
    2019: NDVI_2019,
    2021: NDVI_2021,
    2024: NDVI_2024,
}

green_nir_by_year = {
    2015: (G1, NIR1),
    2017: (G2, NIR2),
    2019: (G3, NIR3),
    2021: (G4, NIR4),
    2024: (G5, NIR5),
}

with np.errstate(divide="ignore", invalid="ignore"):
    ndwi_rasters = {
        year: (green - nir) / (green + nir)
        for year, (green, nir) in green_nir_by_year.items()
    }


def smooth_index(index, valid):
    values = np.zeros_like(index, dtype=np.float32)
    np.copyto(values, index, where=valid)
    weights = valid.astype(np.float32)
    smoothed_values = cv2.GaussianBlur(values, (5, 5), 0)
    smoothed_weights = cv2.GaussianBlur(weights, (5, 5), 0)

    smoothed = np.full_like(index, np.nan, dtype=np.float32)
    np.divide(
        smoothed_values,
        smoothed_weights,
        out=smoothed,
        where=smoothed_weights > 0,
    )
    smoothed[~valid] = np.nan
    return smoothed


def classify_indices(ndvi, ndwi):
    valid = np.isfinite(ndvi) & np.isfinite(ndwi)
    if not np.any(valid):
        raise ValueError("NDVI and NDWI rasters contain no overlapping finite pixels.")

    smoothed_ndvi = smooth_index(ndvi, valid)
    smoothed_ndwi = smooth_index(ndwi, valid)
    water_threshold = np.percentile(smoothed_ndwi[valid], WATER_PERCENTILE)
    vegetation_threshold = np.percentile(smoothed_ndvi[valid], VEGETATION_PERCENTILE)
    water = valid & (smoothed_ndwi > water_threshold)
    vegetation = valid & ~water & (smoothed_ndvi > vegetation_threshold)
    other = valid & ~water & ~vegetation
    return water, vegetation, other


class_masks_by_year = {
    year: classify_indices(ndvi, ndwi_rasters[year])
    for year, ndvi in ndvi_rasters.items()
}

### Vegetation extent and thresholding
veg_2015 = class_masks_by_year[2015][1]
veg_2017 = class_masks_by_year[2017][1]
veg_2019 = class_masks_by_year[2019][1]
veg_2021 = class_masks_by_year[2021][1]
veg_2024 = class_masks_by_year[2024][1]

### Binary masks for vegetation extent
veg_mask_2015 = veg_2015.astype(np.uint8) * 255
veg_mask_2017 = veg_2017.astype(np.uint8) * 255
veg_mask_2019 = veg_2019.astype(np.uint8) * 255
veg_mask_2021 = veg_2021.astype(np.uint8) * 255
veg_mask_2024 = veg_2024.astype(np.uint8) * 255

### NDVI image mask
NDVI_mask_2015 = cv2.applyColorMap(((NDVI_2015 + 1) * 127.5).astype(np.uint8), cv2.COLORMAP_WINTER)
NDVI_mask_2017 = cv2.applyColorMap(((NDVI_2017 + 1) * 127.5).astype(np.uint8), cv2.COLORMAP_WINTER)
NDVI_mask_2019 = cv2.applyColorMap(((NDVI_2019 + 1) * 127.5).astype(np.uint8), cv2.COLORMAP_WINTER)
NDVI_mask_2021 = cv2.applyColorMap(((NDVI_2021 + 1) * 127.5).astype(np.uint8), cv2.COLORMAP_WINTER)
NDVI_mask_2024 = cv2.applyColorMap(((NDVI_2024 + 1) * 127.5).astype(np.uint8), cv2.COLORMAP_WINTER)

### Export NDVI and vegetation extent masks as .tif files
ndvi_by_year = {
    2015: (NDVI_2015, profile_2015),
    2017: (NDVI_2017, profile_2017),
    2019: (NDVI_2019, profile_2019),
    2021: (NDVI_2021, profile_2021),
    2024: (NDVI_2024, profile_2024),
}

vegetation_signal_summary = []

for year, (ndvi, source_profile) in ndvi_by_year.items():
    with rasterio.open(f"Final_project/NDVI_{year}.tif", "w",
                       driver="GTiff", width=ndvi.shape[1],
                       height=ndvi.shape[0], count=1, dtype=ndvi.dtype) as dst:
        dst.write(ndvi, 1)

    water, vegetation, other = class_masks_by_year[year]
    vegetation_pixel_count = int(np.count_nonzero(vegetation))
    if vegetation_pixel_count == 0:
        raise ValueError(f"No vegetation pixels found for {year}.")
    mean_vegetation_signal = (
        np.sum(ndvi, where=vegetation, dtype=np.float64) / vegetation_pixel_count
    )
    vegetation_signal_summary.append({
        "year": year,
        "vegetation_pixel_count": vegetation_pixel_count,
        "mean_vegetation_ndvi": float(mean_vegetation_signal),
    })

    rgb = np.zeros((3, *ndvi.shape), dtype=np.uint8)
    rgb[0, other] = 255
    rgb[1, vegetation] = 255
    rgb[2, water] = 255

    class_profile = source_profile.copy()
    class_profile.update(
        driver="GTiff",
        count=3,
        dtype="uint8",
        nodata=0,
        photometric="RGB",
        interleave="pixel",
    )
    with rasterio.open(f"Final_project/NDVI_classes_{year}.tif", "w",
                       **class_profile) as dst:
        dst.write(rgb)

with open(
    "Final_project/vegetation_signal_by_year.csv",
    "w",
    newline="",
    encoding="utf-8",
) as signal_file:
    writer = csv.DictWriter(
        signal_file,
        fieldnames=("year", "vegetation_pixel_count", "mean_vegetation_ndvi"),
    )
    writer.writeheader()
    writer.writerows(vegetation_signal_summary)

### Determine the change in vegetation extent between each year
veg_change_1 = veg_2017.astype(np.int8) - veg_2015.astype(np.int8)
veg_change_2 = veg_2019.astype(np.int8) - veg_2017.astype(np.int8)
veg_change_3 = veg_2021.astype(np.int8) - veg_2019.astype(np.int8)
veg_change_4 = veg_2024.astype(np.int8) - veg_2021.astype(np.int8)

print("Vegetation change from 2015 to 2017:", np.sum(veg_change_1))
print("Vegetation change from 2017 to 2019:", np.sum(veg_change_2))
print("Vegetation change from 2019 to 2021:", np.sum(veg_change_3))
print("Vegetation change from 2021 to 2024:", np.sum(veg_change_4))