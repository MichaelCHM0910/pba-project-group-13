# Group 13 - 控制其他音樂特徵後，舞感和熱門度的關係
library(tidyverse)
library(here)

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # 係數 = 舞感 +0.1 時熱門度變幾分

# 1. 只控制曲風（= Milestone 4 的模型 2）
m_base <- lm(popularity ~ dance10 + factor(track_genre), data = songs)

# 2. 再加上其他音樂特徵
m_ctrl <- lm(popularity ~ dance10 + energy + valence + loudness + tempo +
               duration_min + explicit + factor(track_genre), data = songs)

# 比較：加了其他特徵後，舞感的係數有沒有變？
c(only_genre = unname(coef(m_base)["dance10"]),
  with_controls = unname(coef(m_ctrl)["dance10"]))
c(r2_only_genre = summary(m_base)$r.squared,
  r2_with_controls = summary(m_ctrl)$r.squared)

# 3. 哪個特徵最重要？把連續變數標準化（單位 = 1 個標準差），係數才能互相比較
songs_z <- songs |>
  mutate(across(c(danceability, energy, valence, loudness, tempo, duration_min),
                ~ as.numeric(scale(.x))))
m_z <- lm(popularity ~ danceability + energy + valence + loudness + tempo +
            duration_min + explicit + factor(track_genre), data = songs_z)
importance <- tibble(feature = names(coef(m_z))[2:8],
                     effect  = unname(coef(m_z)[2:8]),
                     p_value = summary(m_z)$coefficients[2:8, 4]) |>
  arrange(desc(abs(effect)))
importance

# 4. 圖：各特徵的效果大小
fig4 <- ggplot(importance, aes(x = effect, y = reorder(feature, abs(effect)))) +
  geom_col(aes(fill = effect > 0), show.legend = FALSE) +
  geom_vline(xintercept = 0) +
  labs(title = "Figure 4. Audio features and popularity (within genre)",
       x = "Change in popularity for +1 SD (explicitTRUE: explicit vs not)",
       y = NULL,
       caption = "Model: popularity ~ all audio features + genre fixed effects") +
  theme_minimal(base_size = 11)
fig4
ggsave(here("figures", "fig4_feature_effects.png"), fig4, width = 7, height = 4, dpi = 300)
# ---- Results ------------------------------------------------------
# (1) Danceability coefficient (per +0.1): 0.33 with genre only -> 0.40 with all
#     audio features. The danceability effect holds, and grows slightly,
#     after controlling for energy, valence, loudness, tempo, duration and explicit.
# (2) R-squared: 0.396 -> 0.399. All six extra audio features add only
#     0.3 percentage points; genre explains far more than the sound itself.
# (3) Standardized effects (per +1 SD, within genre; all p < 0.001 except tempo):
#     explicit +1.81 (yes vs no), loudness +1.29, energy -0.98,
#     danceability +0.71, valence -0.67, duration -0.27, tempo +0.03 (p = 0.61).
#     Louder, explicit, more danceable, less energetic and sadder songs
#     tend to be more popular. Tempo is unrelated.
# 中文：控制其他特徵後，舞感效果仍在（0.33 → 0.40）；但所有音樂特徵加起來
#       只多解釋 0.3%，歌紅不紅主要和曲風（及資料外的因素）有關。