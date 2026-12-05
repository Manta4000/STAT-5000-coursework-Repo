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
vegetation_by_year <- vegetation_by_year[order(vegetation_by_year$year), ]

if (nrow(vegetation_by_year) < 2 ||
    any(!is.finite(vegetation_by_year$year)) ||
    anyDuplicated(vegetation_by_year$year)) {
  stop("At least two unique, valid vegetation years are required.")
}

year_gaps <- diff(vegetation_by_year$year)
if (any(year_gaps <= 0)) {
  stop("Vegetation years must be in increasing order.")
}

change_units <- abs(round(diff(
  vegetation_by_year$vegetation_extent_percent
) * 100))
# Extents are rounded to 0.01 percentage points, used here as Poisson count units.
vegetation_changes <- data.frame(
  start_year = head(vegetation_by_year$year, -1),
  end_year = tail(vegetation_by_year$year, -1),
  interval_midpoint = (
    head(vegetation_by_year$year, -1) +
      tail(vegetation_by_year$year, -1)
  ) / 2,
  interval_years = year_gaps,
  signed_change_percentage_points = diff(
    vegetation_by_year$vegetation_extent_percent
  ),
  absolute_change_hundredths = change_units,
  annualized_absolute_change_percentage_points =
    change_units / 100 / year_gaps
)

if (sum(vegetation_changes$absolute_change_hundredths) > 0) {
  change_rate <- sum(vegetation_changes$absolute_change_hundredths) /
    sum(vegetation_changes$interval_years)
  vegetation_changes$lambda_hundredths <-
    change_rate * vegetation_changes$interval_years
} else {
  vegetation_changes$lambda_hundredths <- 0
}

vegetation_changes$lambda_percentage_points <-
  vegetation_changes$lambda_hundredths / 100
vegetation_changes$poisson_probability_observed <- dpois(
  vegetation_changes$absolute_change_hundredths,
  lambda = vegetation_changes$lambda_hundredths
)
if (nrow(vegetation_changes) >= 3 &&
    length(unique(
      vegetation_changes$annualized_absolute_change_percentage_points
    )) > 1) {
  time_correlation <- cor.test(
    vegetation_changes$interval_midpoint,
    vegetation_changes$annualized_absolute_change_percentage_points,
    method = "spearman",
    exact = FALSE
  )
  time_correlation_rho <- unname(time_correlation$estimate)
  time_trend_p_value <- time_correlation$p.value
} else {
  time_correlation_rho <- NA_real_
  time_trend_p_value <- NA_real_
}
vegetation_changes$time_correlation_rho <- time_correlation_rho
vegetation_changes$time_trend_p_value <- time_trend_p_value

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

vegetation_signal_by_year <- read.csv(file.path(
  "Final_project",
  "vegetation_signal_by_year.csv"
))
signal_columns <- c(
  "year",
  "vegetation_pixel_count",
  "mean_vegetation_ndvi"
)
if (!all(signal_columns %in% names(vegetation_signal_by_year))) {
  stop("The vegetation signal file is missing required columns.")
}
if (any(!is.finite(as.matrix(
  vegetation_signal_by_year[, signal_columns]
))) || anyDuplicated(vegetation_signal_by_year$year)) {
  stop("The vegetation signal data contain invalid or duplicate values.")
}

signal_and_gauge_data <- merge(
  vegetation_signal_by_year,
  paired_data[, c("year", "average_stream_height")],
  by = "year",
  all = FALSE,
  sort = TRUE
)
if (nrow(signal_and_gauge_data) < 2) {
  stop("At least two years with both vegetation signal and gauge data are required.")
}

signal_descriptive_statistics <- rbind(
  describe_variable(
    signal_and_gauge_data$mean_vegetation_ndvi,
    "Mean vegetation NDVI"
  ),
  describe_variable(
    signal_and_gauge_data$vegetation_pixel_count,
    "Vegetation pixel count"
  )
)
signal_correlation_matrix <- cor(
  signal_and_gauge_data[
    , c("mean_vegetation_ndvi", "average_stream_height")
  ],
  method = "pearson"
)
signal_correlation_test <- cor.test(
  signal_and_gauge_data$mean_vegetation_ndvi,
  signal_and_gauge_data$average_stream_height,
  method = "pearson"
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
print(vegetation_changes)
print(signal_descriptive_statistics)
print(signal_correlation_matrix)
print(signal_correlation_test)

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
write.csv(
  vegetation_changes,
  file.path(output_dir, "poisson_vegetation_change_by_year.csv"),
  row.names = FALSE
)
write.csv(
  signal_and_gauge_data,
  file.path(output_dir, "vegetation_signal_and_gauge_data.csv"),
  row.names = FALSE
)
write.csv(
  signal_descriptive_statistics,
  file.path(output_dir, "vegetation_signal_descriptive_statistics.csv"),
  row.names = FALSE
)
write.csv(
  signal_correlation_matrix,
  file.path(output_dir, "vegetation_signal_gauge_correlation.csv")
)

if (is.na(time_trend_p_value)) {
  cat(
    "Time correlation could not be tested; at least three intervals ",
    "with variable vegetation changes are required.\n",
    sep = ""
  )
} else if (time_trend_p_value < 0.05) {
  cat(
    "Spearman test indicates a significant time correlation in annualized ",
    "vegetation change magnitude (rho = ",
    signif(time_correlation_rho, 3),
    ", p = ",
    signif(time_trend_p_value, 3),
    ").\n",
    sep = ""
  )
} else {
  cat(
    "Spearman test found no significant time correlation in annualized ",
    "vegetation change magnitude (rho = ",
    signif(time_correlation_rho, 3),
    ", p = ",
    signif(time_trend_p_value, 3),
    ").\n",
    sep = ""
  )
}

png(
  file.path(output_dir, "vegetation_signal_by_year.png"),
  width = 800,
  height = 600,
  res = 120
)
plot(
  signal_and_gauge_data$year,
  signal_and_gauge_data$mean_vegetation_ndvi,
  type = "b",
  pch = 19,
  xlab = "Imagery year",
  ylab = "Mean vegetation NDVI",
  main = "Vegetation signal strength by year"
)
dev.off()

png(
  file.path(output_dir, "vegetation_signal_vs_gauge_height.png"),
  width = 800,
  height = 600,
  res = 120
)
plot(
  signal_and_gauge_data$mean_vegetation_ndvi,
  signal_and_gauge_data$average_stream_height,
  pch = 19,
  xlab = "Mean vegetation NDVI",
  ylab = "Average gage height (ft)",
  main = sprintf(
    "Vegetation signal vs. gage height\nPearson r = %.3f, p = %.3g",
    unname(signal_correlation_test$estimate),
    signal_correlation_test$p.value
  )
)
text(
  signal_and_gauge_data$mean_vegetation_ndvi,
  signal_and_gauge_data$average_stream_height,
  labels = signal_and_gauge_data$year,
  pos = 3,
  cex = 0.8
)
abline(
  lm(average_stream_height ~ mean_vegetation_ndvi, data = signal_and_gauge_data),
  col = "blue",
  lty = 2
)
dev.off()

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