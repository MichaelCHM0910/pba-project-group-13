# Group 13 - Showcase demo (12/21)
# Open this file in RStudio and run it step by step with Ctrl+Enter.
# Every step takes a few seconds; the plot in section 3 takes about 5 seconds.

# ---- 0. Packages ----
library(tidyverse)
library(here)
library(sandwich)   # robust standard errors
library(fixest)     # artist fixed effects

# ---- 1. Data: one row = one song ----
songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # so a slope = points per +0.1
nrow(songs)                             # 81,344 songs
n_distinct(songs$track_genre)           # 113 genres
songs |> select(track_name, artists, track_genre, popularity, danceability) |> slice(1:5)

# Why we clean: the raw data lists the same song many times
raw_path <- here("data", "raw", "spotify_tracks.csv")
if (file.exists(raw_path)) {
  read_csv(raw_path, show_col_types = FALSE, name_repair = "unique_quiet") |>
    filter(track_name == "Thunder", artists == "Imagine Dragons") |>
    select(track_name, album_name, track_genre, popularity)
}
# After cleaning: one row
songs |> filter(track_name == "Thunder", artists == "Imagine Dragons") |>
  select(track_name, album_name, track_genre, popularity)

# ---- 2. Main result: all songs vs. within genre ----
m1 <- lm(popularity ~ dance10, data = songs)                        # all songs
m2 <- lm(popularity ~ dance10 + factor(track_genre), data = songs)  # within genre
c(all_songs = coef(m1)["dance10"], within_genre = coef(m2)["dance10"])  # 1.05 -> 0.33
sqrt(vcovHC(m2, type = "HC2")["dance10", "dance10"])                # robust SE: 0.04
c(r2_dance_only = summary(m1)$r.squared, r2_with_genre = summary(m2)$r.squared)

# ---- 3. Plot: the raw data ----
ggplot(songs, aes(danceability, popularity)) +
  geom_point(alpha = 0.04, size = 0.5) +
  geom_smooth(method = "gam", formula = y ~ s(x, bs = "cs"), colour = "red") +
  labs(x = "Danceability", y = "Popularity (0-100)") +
  theme_minimal(base_size = 16)

# ---- 4. Bootstrap 95% CI (100 draws here, 500 in the report) ----
slope_within <- function(d) {           # genre-demeaned slope = genre fixed effects
  x <- d$dance10    - ave(d$dance10,    d$track_genre)
  y <- d$popularity - ave(d$popularity, d$track_genre)
  sum(x * y) / sum(x * x)
}
set.seed(13)
boot <- replicate(100, slope_within(songs[sample(nrow(songs), replace = TRUE), ]))
quantile(boot, c(0.025, 0.975))         # about [0.25, 0.40]

# ---- 5. The slope differs by genre ----
for (g in c("classical", "pop", "hip-hop")) {
  m <- lm(popularity ~ dance10, data = filter(songs, track_genre == g))
  cat(sprintf("%-10s slope per +0.1 = %+.2f\n", g, coef(m)["dance10"]))
}

# ---- 6. Songs by the same artist ----
feols(popularity ~ dance10 | artists + track_genre, data = songs, cluster = ~artists)  # about 0.35

# ---- 7. Interactive app ----
shiny::runApp(here("app"), launch.browser = TRUE)  # opens in the browser; press Esc to stop
