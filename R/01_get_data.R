# 01_get_data.R
# Download the Spotify Tracks Dataset and save a cleaned, one-row-per-song file.
# Paths are built with here(), so it works from any working directory
# (and when another file source()s it, e.g. the final report).
#
# Source: "Spotify Tracks Dataset" by Maharshi Pandya, collected from the Spotify Web API.
#   Kaggle:       https://www.kaggle.com/datasets/maharshipandya/-spotify-tracks-dataset
#   Hugging Face: https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset
# Codebook: data/codebook.md

library(tidyverse)
library(here)

raw_url  <- "https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset/resolve/main/dataset.csv"
raw_path <- here("data", "raw", "spotify_tracks.csv")

# 1. Download the raw file once (data/raw/ is git-ignored) -------------------
dir.create(here("data", "raw"), recursive = TRUE, showWarnings = FALSE)
if (!file.exists(raw_path)) {
  old <- options(timeout = max(300, getOption("timeout")))  # allow up to 5 minutes
  download.file(raw_url, raw_path, mode = "wb")
  options(old)                                             # restore the setting
}

tracks_raw <- read_csv(raw_path, show_col_types = FALSE,
                       name_repair = "unique_quiet")  # first column is an unnamed row index
message("Raw rows: ", nrow(tracks_raw))  # 114,000 rows: 1,000 tracks for each of 114 genres

# 2. Clean ---------------------------------------------------------------------
# (a) The same track_id can be listed under several genres, so keep it once,
#     under the first genre it appears with.
tracks_unique <- tracks_raw |>
  distinct(track_id, .keep_all = TRUE)
message("Unique track_ids: ", nrow(tracks_unique))  # 89,741

# (b) The same song (same title and artists) often appears again on
#     compilation albums (e.g. "Halloween Party 2022") under a different
#     track_id. These copies usually have popularity 0 even when the original
#     is a hit, so they are not "unpopular songs". Keep one row per song:
#     the version with the highest popularity.
tracks <- tracks_unique |>
  arrange(desc(popularity)) |>
  distinct(track_name, artists, .keep_all = TRUE) |>
  mutate(duration_min = duration_ms / 60000) |>
  select(track_id, track_name, artists, album_name, popularity, danceability,
         track_genre, energy, loudness, valence, tempo, duration_min, explicit,
         speechiness, acousticness, instrumentalness, liveness,
         key, mode, time_signature) |>
  arrange(track_genre, desc(popularity))
message("Unique songs: ", nrow(tracks))  # unique songs after removing duplicate versions

# 3. Save the cleaned file -----------------------------------------------------
# Stop if the data changed since the analysis was written
stopifnot(nrow(tracks_raw) == 114000,
          nrow(tracks) == 81344)
write_csv(tracks, here("data", "spotify_tracks_clean.csv"))
