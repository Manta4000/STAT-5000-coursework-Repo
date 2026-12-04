gauge_series <- list(
  "2015" = read.csv(file.path(
    "Final_project", "Salmon_Creek_Guage_data", "primary-time-series_2015.csv"
  )),
  "2017" = read.csv(file.path(
    "Final_project", "Salmon_Creek_Guage_data", "primary-time-series_2017.csv"
  )),
  "2019" = read.csv(file.path(
    "Final_project", "Salmon_Creek_Guage_data", "primary-time-series_2019.csv"
  )),
  "2021" = read.csv(file.path(
    "Final_project", "Salmon_Creek_Guage_data", "primary-time-series_2021.csv"
  )),
  "2024" = read.csv(file.path(
    "Final_project", "Salmon_Creek_Guage_data", "primary-time-series_2024.csv"
  ))
)

date_windows <- list(
  "2015" = c(start = "2015-07-10", end = "2015-07-24"),
  "2017" = c(start = "2017-10-03", end = "2017-10-17"),
  "2019" = c(start = "2019-09-04", end = "2019-09-18"),
  "2021" = c(start = "2021-10-01", end = "2021-10-31"),
  "2024" = c(start = "2024-10-04", end = "2024-10-18")
)

average_stream_height <- function(series, year, window) {
  measurement_dates <- as.Date(substr(series$time, 1, 10), format = "%Y-%m-%d")
  start_date <- as.Date(window[["start"]])
  end_date <- as.Date(window[["end"]])
  in_window <- !is.na(measurement_dates) &
    measurement_dates >= start_date &
    measurement_dates <= end_date

  values <- as.numeric(series$value[in_window])
  values <- values[is.finite(values)]
  if (length(values) == 0) {
    stop("No valid gauge measurements found for ", year, " in the specified window.")
  }

  data.frame(
    year = as.integer(year),
    window_start = window[["start"]],
    window_end = window[["end"]],
    measurement_count = length(values),
    total_stream_height = sum(values),
    average_stream_height = mean(values)
  )
}

stream_height_summary <- do.call(
  rbind,
  lapply(names(gauge_series), function(year) {
    average_stream_height(
      gauge_series[[year]],
      year,
      date_windows[[year]]
    )
  })
)
rownames(stream_height_summary) <- NULL

print(stream_height_summary)
