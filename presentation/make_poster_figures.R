# Group 13 - Large-text figures for the poster (saved to presentation/poster_figures/)
# Same calculations as the report with larger text; sizes are the real sizes on the A1 portrait poster (half column = 25.9 cm),
# so font sizes here = printed font sizes. Transparent background, no titles (the poster block title states the point).
library(tidyverse)
library(here)
library(sandwich)
library(fixest)

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)
out <- here("presentation", "poster_figures")
dir.create(out, showWarnings = FALSE, recursive = TRUE)
clear <- element_rect(fill = "transparent", colour = NA)
theme_set(theme_minimal(base_size = 24) +
            theme(plot.background = clear, panel.background = clear, legend.background = clear,
                  text = element_text(colour = "#1F2A44"),
                  axis.text = element_text(size = 21, colour = "#1F2A44"),
                  panel.grid.major = element_line(colour = "grey82"),
                  panel.grid.minor = element_blank(),
                  plot.caption = element_text(size = 17, colour = "grey30")))
se2 <- function(m, v = "dance10") sqrt(diag(vcovHC(m, type = "HC2")))[v]
save <- function(p, name, w = 25.9, h = 12) ggsave(file.path(out, name), p, width = w, height = h,
                                                   units = "cm", dpi = 300, bg = "transparent")

# ---- A. Raw data -----------------------------------------------------------
pA <- ggplot(songs, aes(danceability, popularity)) +
  geom_point(alpha = 0.04, size = 0.7) +
  geom_smooth(method = "gam", formula = y ~ s(x, bs = "cs"), colour = "red", linewidth = 2) +
  labs(x = "Danceability (0-1)", y = "Popularity (0-100)",
       caption = "One point per song. Red line = smooth trend.")
save(pA, "A_overall.png")

# ---- B. Coefficient "ladder": how much is left as controls are added -------
m1 <- lm(popularity ~ dance10, data = songs)
m2 <- lm(popularity ~ dance10 + factor(track_genre), data = songs)
m_full <- lm(popularity ~ dance10 + energy + valence + loudness + tempo + duration_min +
               explicit + speechiness + acousticness + instrumentalness + liveness +
               factor(key) + factor(mode) + factor(time_signature) + factor(track_genre),
             data = songs)
m_artist <- feols(popularity ~ dance10 | artists + track_genre, data = songs,
                  cluster = ~artists, notes = FALSE)
ladder <- tibble(
  comparison = c("All\nsongs", "Same\ngenre", "+ all audio\nfeatures", "Same\nartist"),
  estimate = c(coef(m1)[["dance10"]], coef(m2)[["dance10"]], coef(m_full)[["dance10"]],
               coef(m_artist)[["dance10"]]),
  se = c(se2(m1), se2(m2), se2(m_full), se(m_artist)[["dance10"]])
) |>
  mutate(comparison = fct_inorder(comparison), headline = comparison == "Same\ngenre")
pB <- ggplot(ladder, aes(comparison, estimate, fill = headline)) +
  geom_col(width = 0.6, show.legend = FALSE) +
  geom_errorbar(aes(ymin = estimate - 1.96 * se, ymax = estimate + 1.96 * se), width = 0.15) +
  geom_text(aes(label = sprintf("%.2f", estimate), y = estimate + 1.96 * se + 0.12),
            size = 11, fontface = "bold", colour = "#1F2A44") +
  scale_fill_manual(values = c(`TRUE` = "#d7301f", `FALSE` = "grey60")) +
  labs(x = NULL, y = "Popularity points\nper +0.1 danceability",
       caption = "Bars = OLS estimates; lines = 95% CI") +
  scale_y_continuous(limits = c(0, 1.35), breaks = c(0, 0.5, 1)) +
  theme(panel.grid.major = element_blank(), axis.line.x = element_line(colour = "grey50"))
save(pB, "B_estimates.png", h = 12)

# ---- C. Levelling off: binned points + squared-term curve ------------------
quad_terms <- c("dance10", "I(dance10^2)")
m_quad <- lm(popularity ~ dance10 + I(dance10^2) + factor(track_genre), data = songs)
songs <- songs |> mutate(dance_bin = cut(danceability, breaks = c(0, seq(0.2, 1, by = 0.1)),
                                         include.lowest = TRUE))
m_bin <- lm(popularity ~ dance_bin + factor(track_genre), data = songs)
mean_pop <- mean(songs$popularity)
grid <- seq(min(songs$danceability[songs$danceability > 0]), max(songs$danceability), length.out = 100)
X <- cbind(grid * 10 - mean(songs$dance10), (grid * 10)^2 - mean(songs$dance10^2))
V <- vcovHC(m_quad, type = "HC2")[quad_terms, quad_terms]
curve_df <- tibble(danceability = grid, fit = mean_pop + as.numeric(X %*% coef(m_quad)[quad_terms]),
                   se = sqrt(rowSums((X %*% V) * X)))
bin_terms <- paste0("dance_bin", levels(songs$dance_bin)[-1])
share <- as.numeric(prop.table(table(songs$dance_bin)))
L <- (diag(length(share)) - rep(1, length(share)) %o% share)[, -1]
V_bin <- vcovHC(m_bin, type = "HC2")[bin_terms, bin_terms]
bin_df <- songs |> group_by(dance_bin) |> summarise(danceability = mean(danceability)) |>
  mutate(fit = mean_pop + as.numeric(L %*% coef(m_bin)[bin_terms]),
         se = sqrt(rowSums((L %*% V_bin) * L)))
pC <- ggplot(curve_df, aes(danceability, fit)) +
  geom_ribbon(aes(ymin = fit - 1.96 * se, ymax = fit + 1.96 * se), fill = "red", alpha = 0.15) +
  geom_line(colour = "red", linewidth = 1.8) +
  geom_pointrange(data = bin_df, aes(ymin = fit - 1.96 * se, ymax = fit + 1.96 * se),
                  size = 0.9, linewidth = 1.2) +
  scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.2)) +
  labs(x = "Danceability (0-1)", y = "Popularity\n(adjusted for genre)",
       caption = "Dots = groups of songs; red = quadratic model; 95% CI; y-axis zoomed in")
save(pC, "C_levels_off.png", h = 11.8)

# ---- D. Slope in each genre ------------------------------------------------
genre_slopes <- songs |>
  group_by(track_genre) |>
  group_modify(~ { m <- lm(popularity ~ dance10, data = .x)
                   tibble(estimate = coef(m)[["dance10"]], se = se2(m)) }) |>
  ungroup() |>
  mutate(ci_low = estimate - 1.96 * se, ci_high = estimate + 1.96 * se,
         sign = case_when(ci_low > 0 ~ "Positive (29)", ci_high < 0 ~ "Negative (17)",
                          TRUE ~ "Unclear (67)"),
         rank = rank(estimate, ties.method = "first"))
show_labels <- c("classical", "hip-hop", "pop", "dance", "sleep")
pD <- ggplot(genre_slopes, aes(rank, estimate, colour = sign)) +
  geom_hline(yintercept = 0, colour = "grey40") +
  geom_pointrange(aes(ymin = ci_low, ymax = ci_high), size = 0.3, linewidth = 0.7) +
  ggrepel::geom_label_repel(data = filter(genre_slopes, track_genre %in% show_labels),
                            aes(label = track_genre), colour = "black", size = 8,
                            fill = "white", min.segment.length = 0, segment.size = 0.8,
                            nudge_y = ifelse(filter(genre_slopes, track_genre %in% show_labels)$track_genre %in%
                                               c("pop", "dance"), 4.5, -4),
                            max.overlaps = Inf, seed = 13) +
  scale_colour_manual(values = c("Positive (29)" = "#1b7837", "Negative (17)" = "#c51b7d",
                                 "Unclear (67)" = "grey65")) +
  labs(x = NULL, y = "Popularity points\nper +0.1 danceability", colour = NULL,
       caption = "Each line = one genre (95% CI), ordered from lowest to highest slope") +
  theme(legend.position = "top", legend.text = element_text(size = 22), axis.text.x = element_blank(),
        panel.grid.major.x = element_blank(), panel.grid.minor.x = element_blank())
save(pD, "D_genre_slopes.png", h = 11.8)

message("Saved poster figures to ", out)
