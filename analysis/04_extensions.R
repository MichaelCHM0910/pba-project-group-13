# Group 13 - 延伸分析：舞感的平方項、舞感 × 曲風交互作用
library(tidyverse)
library(here)

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # 係數 = 舞感 +0.1 時熱門度變幾分

# 1. 平方項：檢查「先升後平」的彎曲形狀
m_quad <- lm(popularity ~ dance10 + I(dance10^2) + factor(track_genre), data = songs)
summary(m_quad)$coefficients[2:3, ]
# Result: dance10 = +1.06 (p < 0.001), dance10^2 = -0.068 (p < 0.001)
# Adding a squared term shows an inverted-U shape: within genre, popularity
# rises with danceability up to about 0.78 and then declines slightly
# (both terms p < 0.001).
# 中文：控制曲風後，舞感約 0.78 以下越能跳越紅，超過後略降（倒 U 形）。

# 2. 交互作用：各曲風的斜率是否不同
m2    <- lm(popularity ~ dance10 + factor(track_genre), data = songs)
m_int <- lm(popularity ~ dance10 * factor(track_genre), data = songs)
anova(m2, m_int)   # p 值很小 → 斜率確實因曲風而異
# Result: F = 10.89, df = 112, p < 2.2e-16
# The danceability slope differs significantly across genres (e.g. positive in
# rock and classical, negative in hip-hop and dance), confirming Figure 2.
# The improvement in fit is modest (residual sum of squares falls about 1.5%).
# 中文：不同曲風的斜率顯著不同，但多解釋的部分不大。
