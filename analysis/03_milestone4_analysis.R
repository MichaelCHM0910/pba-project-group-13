# Group 13 - Milestone 4: first analysis (danceability -> popularity)
# Outcome: popularity (0-100). One row = one song (same title + artists),
# the cleaned data from Milestone 3 (R/01_get_data.R).
# The numbers here are the same as in analysis/03_milestone4.qmd.
#
# HOW TO USE
# 1. Open the project in RStudio (the repo folder), so here() finds the files.
# 2. First time only: install.packages(c("tidyverse", "here", "modelsummary", "sandwich"))
# 3. Run top to bottom.

library(tidyverse)
library(here)
library(modelsummary)   # builds the regression table
library(sandwich)       # robust standard errors

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE)
nrow(songs)             # 81,344 songs

songs <- songs |>
  mutate(dance10 = danceability * 10)   # so a coefficient = effect of +0.1 danceability

# ---- Models -------------------------------------------------------
m1 <- lm(popularity ~ dance10, data = songs)                       # all songs, no controls
m2 <- lm(popularity ~ dance10 + factor(track_genre), data = songs) # compare songs within a genre
songs_nz <- songs |> filter(popularity > 0)
m3 <- lm(popularity ~ dance10 + factor(track_genre), data = songs_nz)  # drop popularity = 0

models <- list("(1) All songs" = m1,
               "(2) + Genre" = m2,
               "(3) + Genre, no pop. 0" = m3)

# ---- Table --------------------------------------------------------
# coef_omit hides the ~112 genre dummies; keep only the danceability row.
# Shows in the RStudio Viewer.
modelsummary(models,
             vcov = "HC1",                     # robust standard errors
             coef_omit = "genre|Intercept",
             coef_rename = c(dance10 = "Danceability (+0.1)"),
             gof_map = c("nobs", "r.squared"),
             add_rows = tibble(term = "Genre fixed effects",
                               a = "No", b = "Yes", c = "Yes"))

# ---- Bootstrap 95% CIs (500 resamples of songs) -------------------
# Demeaning danceability and popularity within genre gives the same slope
# as a regression with genre dummies, and is much faster to repeat.
set.seed(13)
B <- 500

slope_within <- function(d) {
  x <- d$dance10    - ave(d$dance10,    d$track_genre)
  y <- d$popularity - ave(d$popularity, d$track_genre)
  sum(x * y) / sum(x * x)
}

boot1 <- replicate(B, {
  d <- songs[sample(nrow(songs), replace = TRUE), ]
  coef(lm(popularity ~ dance10, data = d))["dance10"]
})
boot2 <- replicate(B, slope_within(songs[sample(nrow(songs), replace = TRUE), ]))
boot3 <- replicate(B, slope_within(songs_nz[sample(nrow(songs_nz), replace = TRUE), ]))

quantile(boot1, c(0.025, 0.975))   # Model 1
quantile(boot2, c(0.025, 0.975))   # Model 2 (main estimate)
quantile(boot3, c(0.025, 0.975))   # Model 3

# Spread of danceability, for the "how large" sentence
sd(songs$danceability)
