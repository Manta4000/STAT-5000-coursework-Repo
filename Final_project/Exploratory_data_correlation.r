source(file.path("Final_project", "NDVI_filtering.r"))
source(file.path(
  "Final_project",
  "Salmon_Creek_Guage_data",
  "Salmon_Creek_Guage_data.r"
))

vegetation_by_year <- vegetation_extent_summary[
  , c("image", "vegetation_extent_percent")
]
vegetation_by_year$year <- as.integer(sub(
  "^NDVI_classes_([0-9]{4})\\.tif$",
  "\\1",
  vegetation_by_year$image
))

paired_data <- merge(
  vegetation_by_year,
  stream_height_summary,
  by = "year",
  all = FALSE,
  sort = TRUE
)

if (nrow(paired_data) < 2) {
  stop("At least two years with both vegetation and gauge data are required.")
}

analysis_variables <- paired_data[
  , c("vegetation_extent_percent", "average_stream_height")
]
if (any(!is.finite(as.matrix(analysis_variables)))) {
  stop("The paired vegetation and gauge data contain non-finite values.")
}

describe_variable <- function(values, variable_name) {
  data.frame(
    variable = variable_name,
    n = length(values),
    mean = mean(values),
    standard_deviation = sd(values),
    variance = var(values),
    minimum = min(values),
    median = median(values),
    maximum = max(values)
  )
}

descriptive_statistics <- rbind(
  describe_variable(
    paired_data$vegetation_extent_percent,
    "Vegetation extent (%)"
  ),
  describe_variable(
    paired_data$average_stream_height,
    "Average stream height (ft)"
  )
)

colnames(analysis_variables) <- c(
  "Vegetation extent (%)",
  "Average stream height (ft)"
)
covariance_matrix <- cov(analysis_variables)
correlation_matrix <- cor(analysis_variables, method = "pearson")

print(paired_data)
print(descriptive_statistics)
print(covariance_matrix)
print(correlation_matrix)

output_dir <- file.path("Final_project", "exploratory_outputs")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

write.csv(
  paired_data,
  file.path(output_dir, "yearly_vegetation_and_gauge_data.csv"),
  row.names = FALSE
)
write.csv(
  descriptive_statistics,
  file.path(output_dir, "descriptive_statistics.csv"),
  row.names = FALSE
)
write.csv(
  covariance_matrix,
  file.path(output_dir, "covariance_matrix.csv")
)
write.csv(
  correlation_matrix,
  file.path(output_dir, "correlation_matrix.csv")
)

png(
  file.path(output_dir, "yearly_trends.png"),
  width = 1200,
  height = 600,
  res = 120
)
par(mfrow = c(1, 2), mar = c(4.5, 4.5, 3, 1))
plot(
  paired_data$year,
  paired_data$vegetation_extent_percent,
  type = "b",
  pch = 19,
  xaxt = "n",
  xlab = "Imagery year",
  ylab = "Vegetation extent (%)",
  main = "Vegetation extent by year"
)
axis(1, at = paired_data$year, labels = paired_data$year)
plot(
  paired_data$year,
  paired_data$average_stream_height,
  type = "b",
  pch = 19,
  xaxt = "n",
  xlab = "Measurement year",
  ylab = "Average stream height (ft)",
  main = "Average stream height by year"
)
axis(1, at = paired_data$year, labels = paired_data$year)
dev.off()

png(
  file.path(output_dir, "vegetation_vs_stream_height.png"),
  width = 800,
  height = 600,
  res = 120
)
plot(
  paired_data$vegetation_extent_percent,
  paired_data$average_stream_height,
  pch = 19,
  xlab = "Vegetation extent (%)",
  ylab = "Average stream height (ft)",
  main = "Vegetation extent and stream height"
)
text(
  paired_data$vegetation_extent_percent,
  paired_data$average_stream_height,
  labels = paired_data$year,
  pos = 3,
  cex = 0.8
)
abline(
  lm(average_stream_height ~ vegetation_extent_percent, data = paired_data),
  col = "blue",
  lty = 2
)
dev.off()

cat("Exploratory tables and plots saved in ", output_dir, "\n", sep = "")