# Group 13 - 期末延伸分析：
#   (1) 各曲風的舞感斜率（Figure 5）
#   (2) 同一位藝人內的比較（藝人固定效果）：排除「知名藝人的歌本來就比較紅」
#   (3) 標準誤：HC1 vs HC2 vs HC3（HC2 會修正 leverage，期末報告改用 HC2）
library(tidyverse)
library(here)
library(sandwich)   # robust 標準誤
library(fixest)     # 大量固定效果（三萬多位藝人）用 feols 才跑得動

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # 係數 = 舞感 +0.1 時熱門度變幾分

# ---- 1. 各曲風各自的斜率 ---------------------------------------------------
# 每個曲風跑一次 popularity ~ dance10，HC2 標準誤，95% CI
genre_slopes <- songs |>
  group_by(track_genre) |>
  group_modify(~ {
    m  <- lm(popularity ~ dance10, data = .x)
    se <- sqrt(vcovHC(m, type = "HC2")["dance10", "dance10"])
    tibble(n = nrow(.x), estimate = coef(m)[["dance10"]], se = se)
  }) |>
  ungroup() |>
  mutate(ci_low  = estimate - 1.96 * se,
         ci_high = estimate + 1.96 * se,
         sign = case_when(ci_low > 0  ~ "Clearly positive",
                          ci_high < 0 ~ "Clearly negative",
                          TRUE        ~ "Unclear (CI includes 0)"),
         rank = rank(estimate, ties.method = "first"))

count(genre_slopes, sign)
genre_slopes |> arrange(estimate) |> slice(c(1:5, (n() - 4):n()))

# 圖上標出幾個大家熟悉的曲風
show_labels <- c("classical", "hip-hop", "pop", "dance", "rock", "k-pop",
                 "edm", "latin", "sleep")
fig5 <- ggplot(genre_slopes, aes(rank, estimate, colour = sign)) +
  geom_hline(yintercept = 0, colour = "grey40") +
  geom_pointrange(aes(ymin = ci_low, ymax = ci_high), size = 0.15, linewidth = 0.4) +
  ggrepel::geom_text_repel(data = filter(genre_slopes, track_genre %in% show_labels),
                           aes(label = track_genre), colour = "black", size = 3,
                           min.segment.length = 0, box.padding = 0.5,
                           max.overlaps = Inf, seed = 13) +
  scale_colour_manual(values = c("Clearly positive" = "#1b7837",
                                 "Clearly negative" = "#c51b7d",
                                 "Unclear (CI includes 0)" = "grey60")) +
  labs(title = "Figure 5. The danceability slope differs across genres",
       subtitle = "One point per genre (113 genres), ordered from most negative to most positive slope",
       x = "Genres, ordered by slope",
       y = "Popularity points per +0.1 danceability",
       colour = NULL,
       caption = "Separate regression of popularity on danceability in each genre. 95% CI from HC2 robust SEs.") +
  theme_minimal(base_size = 11) +
  theme(legend.position = "top", plot.title.position = "plot",
        axis.text.x = element_blank(), panel.grid.major.x = element_blank(),
        panel.grid.minor.x = element_blank(),
        plot.caption = element_text(size = 8))
fig5
ggsave(here("figures", "fig5_genre_slopes.png"), fig5, width = 7.5, height = 4.5, dpi = 300)

# ---- 2. 同一位藝人內的比較 --------------------------------------------------
# `artists` 是整串演出者（例如 "A;B" 視為一組）。只有一首歌的藝人
# 在藝人固定效果下沒有比較對象，feols 會自動把他們排除。
songs |> count(artists) |> summarise(artists = n(), with_2plus = sum(n >= 2),
                                     songs_in_2plus = sum(n[n >= 2]))

m_genre  <- feols(popularity ~ dance10 | track_genre, data = songs, vcov = "hetero")
m_artist <- feols(popularity ~ dance10 | artists + track_genre, data = songs,
                  cluster = ~artists)
# 再加上所有音訊特徵（同 05_audio_controls.R）
m_artist_full <- feols(popularity ~ dance10 + energy + valence + loudness + tempo +
                         duration_min + explicit + speechiness + acousticness +
                         instrumentalness + liveness + i(key) + i(mode) +
                         i(time_signature) | artists + track_genre,
                       data = songs, cluster = ~artists)
etable(m_genre, m_artist, m_artist_full, keep = "dance10", fitstat = ~ n + r2 + wr2)

# ---- 3. 標準誤：HC1 / HC2 / HC3 ---------------------------------------------
m2 <- lm(popularity ~ dance10 + factor(track_genre), data = songs)
sapply(c("HC1", "HC2", "HC3"), \(t) sqrt(vcovHC(m2, type = t)["dance10", "dance10"]))

# ---- Results ------------------------------------------------------
# (1) Genre slopes (per +0.1, HC2): clearly positive in 29 genres, clearly
#     negative in 17, unclear in 67 (same counts as with HC1 in 04_extensions.R).
#     Most negative: sleep -6.10, breakbeat -2.66, dub -2.48, hip-hop -2.42.
#     Most positive: classical +3.19, latin +3.23 (rock +3.44 but CI includes 0,
#     only 165 songs).
# (2) Within artist: 10,232 artists have 2+ songs (60,138 songs). Comparing songs
#     by the same artist (and genre), +0.1 danceability goes with +0.35 points
#     (cluster-robust SE by artist 0.05), about the same as within genre only
#     (+0.33). With all audio features also controlled: +0.26 (SE 0.05).
#     Artist explains a lot of popularity: R-squared rises from 0.40 to 0.76.
# (3) HC1, HC2 and HC3 give the same standard error to 3 decimals here
#     (0.0411, 0.0411, 0.0412; 81,344 songs, so leverage is tiny).
#     The final report uses HC2.
# 中文：(1) 各曲風斜率差很多，正負都有。(2) 同一位藝人的歌互相比較，舞感 +0.1 仍對應
#       熱門度 +0.35 分，所以結果不是「知名藝人的歌剛好比較好跳」造成的。
#       (3) 樣本很大，三種 robust 標準誤幾乎一樣。
