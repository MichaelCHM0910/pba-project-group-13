# Group 13 - Milestone 4: first analysis (danceability -> popularity)
# Outcome: popularity (0-100). One row = one unique song (first genre listed).

library(tidyverse)
library(modelsummary)   # builds the regression table
library(sandwich)       # robust standard errors

# Finds the data whether this file is in the repo (analysis/ + data/) or in the main project folder
data_file <- c("../data/spotify_tracks_clean.csv", "spotify_clean.csv", "data/spotify_tracks_clean.csv")
data_file <- data_file[file.exists(data_file)][1]
songs <- read_csv(data_file)
nrow(songs)             # should be 89741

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
modelsummary(models,
             vcov = "HC1",                     # robust standard errors
             coef_omit = "genre|Intercept",
             coef_rename = c(dance10 = "Danceability (+0.1)"),
             gof_map = c("nobs", "r.squared"),
             add_rows = tibble(term = "Genre fixed effects",
                               a = "No", b = "Yes", c = "Yes"),
             output = "table4.html")           # open in browser, or knit in Quarto

# ---- Bootstrap 95% CI for the main estimate (Model 2) -------------
set.seed(13)
B <- 500
boot <- replicate(B, {
  d <- songs[sample(nrow(songs), replace = TRUE), ]
  coef(lm(popularity ~ dance10 + factor(track_genre), data = d))["dance10"]
})
quantile(boot, c(0.025, 0.975))

# Same for Model 1 (optional)
boot1 <- replicate(B, {
  d <- songs[sample(nrow(songs), replace = TRUE), ]
  coef(lm(popularity ~ dance10, data = d))["dance10"]
})
quantile(boot1, c(0.025, 0.975))

# Spread of danceability, for the "how large" sentence
sd(songs$danceability)
