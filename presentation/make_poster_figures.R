# Group 13 - 海報用的大字版圖（存到 presentation/poster_figures/）
# 和報告的圖是同一套計算，只是字放大、標題簡化，印成 A1/A0 時 1-2 公尺外看得清楚。
library(tidyverse)
library(here)
library(sandwich)
library(fixest)

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)
out <- here("presentation", "poster_figures")
dir.create(out, showWarnings = FALSE, recursive = TRUE)
theme_set(theme_minimal(base_size = 22) +
            theme(plot.title.position = "plot",
                  plot.title = element_text(face = "bold"),
                  plot.caption = element_text(size = 13, colour = "grey35")))
se2 <- function(m, v = "dance10") sqrt(diag(vcovHC(m, type = "HC2")))[v]
save <- function(p, name, w = 11, h = 6.5) ggsave(file.path(out, name), p, width = w, height = h, dpi = 300, bg = "white")

# ---- A. 原始資料 -----------------------------------------------------------
pA <- ggplot(songs, aes(danceability, popularity)) +
  geom_point(alpha = 0.04, size = 0.7) +
  geom_smooth(method = "gam", formula = y ~ s(x, bs = "cs"), colour = "red", linewidth = 2) +
  labs(title = "81,344 songs: a weak relationship",
       x = "Danceability (0-1)", y = "Popularity (0-100)",
       caption = "One point per song. Red line = smooth trend.")
save(pA, "A_overall.png")

# ---- B. 係數「階梯」：控制越多，數字剩多少 -----------------------------------
m1 <- lm(popularity ~ dance10, data = songs)
m2 <- lm(popularity ~ dance10 + factor(track_genre), data = songs)
m_full <- lm(popularity ~ dance10 + energy + valence + loudness + tempo + duration_min +
               explicit + speechiness + acousticness + instrumentalness + liveness +
               factor(key) + factor(mode) + factor(time_signature) + factor(track_genre),
             data = songs)
m_artist <- feols(popularity ~ dance10 | artists + track_genre, data = songs,
                  cluster = ~artists, notes = FALSE)
ladder <- tibble(
  comparison = c("All songs", "Same genre", "Same genre +\nall audio features", "Same artist\n(and genre)"),
  estimate = c(coef(m1)[["dance10"]], coef(m2)[["dance10"]], coef(m_full)[["dance10"]],
               coef(m_artist)[["dance10"]]),
  se = c(se2(m1), se2(m2), se2(m_full), se(m_artist)[["dance10"]])
) |>
  mutate(comparison = fct_inorder(comparison), headline = comparison == "Same genre")
pB <- ggplot(ladder, aes(comparison, estimate, fill = headline)) +
  geom_col(width = 0.6, show.legend = FALSE) +
  geom_errorbar(aes(ymin = estimate - 1.96 * se, ymax = estimate + 1.96 * se), width = 0.15) +
  geom_text(aes(label = sprintf("%.2f", estimate), y = estimate + 1.96 * se + 0.07),
            size = 9, fontface = "bold") +
  scale_fill_manual(values = c(`TRUE` = "#d7301f", `FALSE` = "grey60")) +
  labs(title = "Most of the raw gap comes from genre",
       x = NULL, y = "Popularity points\nper +0.1 danceability",
       caption = "Bars = OLS estimates with 95% CI (HC2; clustered by artist for the last bar).") +
  theme(panel.grid.major.x = element_blank())
save(pB, "B_estimates.png")

# ---- C. 趨緩：分組點 + 平方項曲線 -------------------------------------------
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
  annotate("text", x = 0.02, y = 36.6, hjust = 0, label = "Rises up to ~0.5-0.6,\nthen levels off", size = 8) +
  scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.2)) +
  labs(title = "Popularity rises, then levels off",
       x = "Danceability (0-1)", y = "Popularity\n(adjusted for genre)",
       caption = "Points = groups of songs; red line = quadratic model; 95% CI. Y-axis zoomed in.")
save(pC, "C_levels_off.png")

# ---- D. 各曲風斜率 ----------------------------------------------------------
genre_slopes <- songs |>
  group_by(track_genre) |>
  group_modify(~ { m <- lm(popularity ~ dance10, data = .x)
                   tibble(estimate = coef(m)[["dance10"]], se = se2(m)) }) |>
  ungroup() |>
  mutate(ci_low = estimate - 1.96 * se, ci_high = estimate + 1.96 * se,
         sign = case_when(ci_low > 0 ~ "Positive (29)", ci_high < 0 ~ "Negative (17)",
                          TRUE ~ "Unclear (67)"),
         rank = rank(estimate, ties.method = "first"))
show_labels <- c("classical", "hip-hop", "pop", "dance", "rock", "latin", "sleep", "k-pop")
pD <- ggplot(genre_slopes, aes(rank, estimate, colour = sign)) +
  geom_hline(yintercept = 0, colour = "grey40") +
  geom_pointrange(aes(ymin = ci_low, ymax = ci_high), size = 0.3, linewidth = 0.7) +
  ggrepel::geom_label_repel(data = filter(genre_slopes, track_genre %in% show_labels),
                            aes(label = track_genre), colour = "black", size = 7,
                            min.segment.length = 0, box.padding = 0.8, max.overlaps = Inf, seed = 13) +
  scale_colour_manual(values = c("Positive (29)" = "#1b7837", "Negative (17)" = "#c51b7d",
                                 "Unclear (67)" = "grey65")) +
  labs(title = "The slope differs across 113 genres",
       x = "Genres, ordered by slope", y = "Popularity points\nper +0.1 danceability", colour = NULL,
       caption = "One regression per genre; 95% CI (HC2).") +
  theme(legend.position = "top", axis.text.x = element_blank(),
        panel.grid.major.x = element_blank(), panel.grid.minor.x = element_blank())
save(pD, "D_genre_slopes.png", w = 13, h = 7)

message("Saved poster figures to ", out)
