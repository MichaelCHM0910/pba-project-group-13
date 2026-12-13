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
# 3. 穩健性：去掉熱門度 0 的歌，倒 U 形還在嗎？
songs_nz  <- songs |> filter(popularity > 0)
m_quad_nz <- lm(popularity ~ dance10 + I(dance10^2) + factor(track_genre), data = songs_nz)
summary(m_quad_nz)$coefficients[2:3, ]# Result (popularity > 0, N = 76,538): dance10 = +1.61, dance10^2 = -0.113
# (both p < 0.001), peak at danceability of about 0.71.
# The inverted-U shape holds, and is even stronger, without the popularity-0 songs.
# 中文：去掉熱門度 0 的歌後，倒 U 形依然成立且更明顯，頂點約 0.71。

# 4. 圖：控制曲風後的倒 U 形曲線
b    <- coef(m_quad)
peak <- unname(-b["dance10"] / (2 * b["I(dance10^2)"]) / 10)   # 頂點（換回 0-1 的舞感）
curve_df <- tibble(danceability = seq(0, 1, by = 0.01)) |>
  mutate(effect = b["dance10"] * danceability * 10 +
           b["I(dance10^2)"] * (danceability * 10)^2)

fig3 <- ggplot(curve_df, aes(danceability, effect)) +
  geom_line(colour = "red", linewidth = 1.2) +
  geom_vline(xintercept = peak, linetype = "dashed") +
  annotate("text", x = peak, y = max(curve_df$effect) / 2,
           label = paste0("peak = ", round(peak, 2)), hjust = 1.1) +
  labs(title = "Figure 3. Danceability and popularity within genre",
       x = "Danceability (0-1)",
       y = "Predicted popularity\n(relative to danceability = 0)",
       caption = "Model: popularity ~ danceability + danceability^2 + genre fixed effects") +
  theme_minimal(base_size = 11)
fig3
ggsave(here("figures", "fig3_inverted_u.png"), fig3, width = 7, height = 4, dpi = 300)
# Figure 3 saved to figures/fig3_inverted_u.png:
# predicted popularity rises with danceability up to about 0.78, then declines.
