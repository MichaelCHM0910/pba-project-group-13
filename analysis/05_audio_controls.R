# Group 13 - 控制其他音樂特徵後，舞感和熱門度的關係
library(tidyverse)
library(here)
library(sandwich)   # robust 標準誤（HC1），和 Milestone 4 一致

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # 係數 = 舞感 +0.1 時熱門度變幾分

# robust 標準誤：從模型 m 取出變數 v 的標準誤
robust_se <- function(m, v) sqrt(diag(vcovHC(m, type = "HC1")))[v]

# 1. 三個模型：控制變數越加越多
# (a) 只控制曲風（= Milestone 4 的模型 2）
m_base <- lm(popularity ~ dance10 + factor(track_genre), data = songs)

# (b) 再加六個特徵
m_six <- lm(popularity ~ dance10 + energy + valence + loudness + tempo +
              duration_min + explicit + factor(track_genre), data = songs)

# (c) 加上資料裡其餘所有特徵（key、mode、time_signature 是類別，用 factor）
m_full <- lm(popularity ~ dance10 + energy + valence + loudness + tempo +
               duration_min + explicit + speechiness + acousticness +
               instrumentalness + liveness + factor(key) + factor(mode) +
               factor(time_signature) + factor(track_genre), data = songs)

# 比較：加了其他特徵後，舞感的係數有沒有變？
models <- list("genre only" = m_base, "+ six features" = m_six,
               "+ all features" = m_full)
comparison <- tibble(
  model     = names(models),
  dance10   = map_dbl(models, ~ coef(.x)["dance10"]),
  se        = map_dbl(models, ~ robust_se(.x, "dance10")),
  r_squared = map_dbl(models, ~ summary(.x)$r.squared)
) |>
  mutate(ci_low = dance10 - 1.96 * se, ci_high = dance10 + 1.96 * se)
comparison

# 對照：完全不放曲風，只用音樂特徵，能解釋多少？
m_audio_only <- update(m_full, . ~ . - factor(track_genre))
summary(m_audio_only)$r.squared

# 2. 檢查：danceability 和 tempo 同時是 0 的歌（多半是 sleep 類，像是測不到）
songs |> filter(danceability == 0, tempo == 0) |> count(track_genre, sort = TRUE)
m_full_no0 <- update(m_full, data = filter(songs, tempo > 0))
c(estimate = unname(coef(m_full_no0)["dance10"]),
  se = unname(robust_se(m_full_no0, "dance10")))

# 3. 把連續變數標準化（單位 = 1 個標準差），係數才能互相比較
features <- c("danceability", "energy", "valence", "loudness", "tempo",
              "duration_min", "speechiness", "acousticness",
              "instrumentalness", "liveness")
songs_z <- songs |>
  mutate(across(all_of(features), ~ as.numeric(scale(.x))))
m_z <- lm(popularity ~ danceability + energy + valence + loudness + tempo +
            duration_min + speechiness + acousticness + instrumentalness +
            liveness + explicit + factor(key) + factor(mode) +
            factor(time_signature) + factor(track_genre), data = songs_z)

terms <- c(features, "explicitTRUE")
associations <- tibble(feature  = terms,
                       estimate = unname(coef(m_z)[terms]),
                       se       = unname(robust_se(m_z, terms))) |>
  mutate(ci_low  = estimate - 1.96 * se,
         ci_high = estimate + 1.96 * se) |>
  arrange(desc(abs(estimate)))
associations

# energy 和 loudness 高度相關，所以兩個係數要小心解讀
cor(songs$energy, songs$loudness)
coef(update(m_z, . ~ . - loudness))["energy"]   # 拿掉 loudness 後的 energy

# 4. 圖：explicit 是「有 / 無」，單位和其他特徵不同，所以放在另一格
labels <- c(danceability = "Danceability", energy = "Energy",
            valence = "Valence (happy vs. sad)", loudness = "Loudness",
            tempo = "Tempo", duration_min = "Song length",
            speechiness = "Speechiness (spoken words)",
            acousticness = "Acousticness",
            instrumentalness = "Instrumentalness (no vocals)",
            liveness = "Liveness (live audience)",
            explicitTRUE = "Explicit lyrics")

plot_data <- associations |>
  mutate(label = labels[feature],
         panel = if_else(feature == "explicitTRUE", "Yes vs. no", "Per +1 SD"),
         highlight = feature == "danceability")

fig4 <- ggplot(plot_data, aes(x = estimate, y = reorder(label, estimate),
                              colour = highlight)) +
  geom_vline(xintercept = 0, colour = "grey40") +
  geom_pointrange(aes(xmin = ci_low, xmax = ci_high), show.legend = FALSE) +
  facet_grid(panel ~ ., scales = "free_y", space = "free_y") +
  scale_colour_manual(values = c(`FALSE` = "grey30", `TRUE` = "red")) +
  labs(title = "Figure 4. Audio features and popularity (within genre)",
       x = "Difference in popularity (points), with 95% CI",
       y = NULL,
       caption = paste0("One model with all features; also controls for genre, ",
                        "key, mode and time signature. Robust (HC1) SEs.")) +
  theme_minimal(base_size = 11) +
  theme(strip.text.y = element_text(angle = 0), plot.title.position = "plot")
fig4
ggsave(here("figures", "fig4_feature_effects.png"), fig4, width = 7, height = 4.5, dpi = 300)

# ---- Results ------------------------------------------------------
# (1) Danceability coefficient (per +0.1, robust 95% CI):
#       genre only      0.33 [0.25, 0.41]
#       + six features  0.40 [0.31, 0.49]
#       + all features  0.31 [0.22, 0.40]   <- main estimate
#     The association stays positive and about the same size after controlling
#     for all the audio features in the dataset.
# (2) R-squared: 0.396 -> 0.402. All the other features together add only
#     0.6 percentage points. Without genre, the features alone explain 6.7%.
# (3) Per +1 SD, within genre: energy -0.99, loudness +0.84, speechiness -0.75,
#     valence -0.72, acousticness -0.68, instrumentalness -0.66,
#     danceability +0.55, liveness -0.48, song length -0.32.
#     Tempo is not distinguishable from 0. Explicit songs are 2.1 points more
#     popular (yes vs. no, so not comparable with the per-SD numbers).
#     All are small on the 0-100 scale, and are associations, not causal effects.
# (4) Energy and loudness are highly correlated (0.76): without loudness, the
#     energy coefficient shrinks from -0.99 to -0.42, so read the two with care.
# (5) The 145 songs with danceability and tempo both 0 (126 of them "sleep") do
#     not matter here: without them the danceability coefficient is still 0.31.
# 中文：控制資料裡所有音樂特徵後，舞感的正向關聯仍在，大小也差不多（0.33 → 0.31）。
#       這些特徵加起來只多解釋約 0.6 個百分點，曲風能解釋的多得多。
