# Group 13 - 延伸分析：舞感的平方項、舞感 × 曲風交互作用
library(tidyverse)
library(here)
library(sandwich)   # robust 標準誤（HC1），和 Milestone 4 一致

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # 係數 = 舞感 +0.1 時熱門度變幾分
songs_nz <- songs |> filter(popularity > 0)   # 穩健性檢查用：去掉熱門度 0 的歌

# 係數表：估計值、robust 標準誤、t 值（只列出 vars 這幾個變數）
robust_table <- function(m, vars) {
  se <- sqrt(diag(vcovHC(m, type = "HC1")))[vars]
  tibble(term = vars, estimate = unname(coef(m)[vars]), se = unname(se)) |>
    mutate(t = estimate / se,
           ci_low = estimate - 1.96 * se, ci_high = estimate + 1.96 * se)
}

# 1. 平方項：關係是直線還是彎的？
quad_terms <- c("dance10", "I(dance10^2)")
m_quad    <- lm(popularity ~ dance10 + I(dance10^2) + factor(track_genre), data = songs)
m_quad_nz <- update(m_quad, data = songs_nz)
robust_table(m_quad, quad_terms)
robust_table(m_quad_nz, quad_terms)

# 2. 高舞感的歌，熱門度真的會下降嗎？
# 平方項顯著只代表線是彎的，不代表後段下降，所以直接檢查後段：
# (a) 只用舞感 0.7 以上的歌，重跑「舞感 + 曲風」，看斜率是不是負的
m_high    <- lm(popularity ~ dance10 + factor(track_genre),
                data = filter(songs, danceability >= 0.7))
m_high_nz <- lm(popularity ~ dance10 + factor(track_genre),
                data = filter(songs_nz, danceability >= 0.7))
robust_table(m_high, "dance10")
robust_table(m_high_nz, "dance10")

# (b) 把舞感分組，不假設任何形狀，看每組的熱門度（控制曲風）
songs <- songs |>
  mutate(dance_bin = cut(danceability, breaks = c(0, seq(0.2, 1, by = 0.1)),
                         include.lowest = TRUE))
m_bin <- lm(popularity ~ dance_bin + factor(track_genre), data = songs)

# 3. 交互作用：各曲風的斜率是否不同
m2    <- lm(popularity ~ dance10 + factor(track_genre), data = songs)
m_int <- lm(popularity ~ dance10 * factor(track_genre), data = songs)
anova(m2, m_int)   # p 值很小 → 斜率確實因曲風而異

# 每個曲風各自的斜率
genre_slopes <- songs |>
  group_by(track_genre) |>
  group_modify(~ robust_table(lm(popularity ~ dance10, data = .x), "dance10")) |>
  ungroup()
genre_slopes |>
  filter(track_genre %in% c("pop", "dance", "hip-hop", "classical", "ambient", "rock"))
genre_slopes |>
  summarise(positive = sum(ci_low > 0), negative = sum(ci_high < 0),
            unclear = sum(ci_low <= 0 & ci_high >= 0))

# 4. 圖：控制曲風後的熱門度（曲線 = 平方項模型，點 = 分組，都附 95% CI）
# 曲線和點都以「全部歌的平均熱門度」為基準，所以可以畫在同一張圖上比較
mean_pop <- mean(songs$popularity)

grid  <- seq(min(songs$danceability[songs$danceability > 0]),
             max(songs$danceability), length.out = 100)
X     <- cbind(grid * 10 - mean(songs$dance10),
               (grid * 10)^2 - mean(songs$dance10^2))
V     <- vcovHC(m_quad, type = "HC1")[quad_terms, quad_terms]
curve_df <- tibble(danceability = grid,
                   fit = mean_pop + as.numeric(X %*% coef(m_quad)[quad_terms]),
                   se  = sqrt(rowSums((X %*% V) * X)))

bin_terms <- paste0("dance_bin", levels(songs$dance_bin)[-1])
share     <- as.numeric(prop.table(table(songs$dance_bin)))   # 每組占多少歌
L         <- (diag(length(share)) - rep(1, length(share)) %o% share)[, -1]
V_bin     <- vcovHC(m_bin, type = "HC1")[bin_terms, bin_terms]
bin_df <- songs |>
  group_by(dance_bin) |>
  summarise(n = n(), danceability = mean(danceability)) |>
  mutate(fit = mean_pop + as.numeric(L %*% coef(m_bin)[bin_terms]),
         se  = sqrt(rowSums((L %*% V_bin) * L)))
bin_df

fig3 <- ggplot(curve_df, aes(danceability, fit)) +
  geom_ribbon(aes(ymin = fit - 1.96 * se, ymax = fit + 1.96 * se),
              fill = "red", alpha = 0.15) +
  geom_line(colour = "red", linewidth = 1) +
  geom_pointrange(data = bin_df, aes(ymin = fit - 1.96 * se, ymax = fit + 1.96 * se),
                  colour = "grey20") +
  scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.2)) +
  labs(title = "Figure 3. Popularity rises with danceability, then levels off",
       subtitle = "Points = groups of songs by danceability; red line = quadratic model; both with 95% CI",
       x = "Danceability (0-1)",
       y = "Popularity, adjusted for genre",
       caption = "Both models control for genre. Robust (HC1) SEs. The y-axis is zoomed in (popularity runs from 0 to 100).") +
  theme_minimal(base_size = 11) +
  theme(plot.title.position = "plot", plot.subtitle = element_text(size = 9),
        plot.caption = element_text(size = 8))
fig3
ggsave(here("figures", "fig3_danceability_curve.png"), fig3, width = 7, height = 4.2, dpi = 300)

# ---- Results ------------------------------------------------------
# (1) The line is curved: the squared term is negative (-0.068, t = -4.4), also
#     without the popularity-0 songs (-0.113, t = -8.3, N = 76,538).
# (2) But we do not find a clear decline at the top. Among songs with
#     danceability of 0.7 or more, the slope is 0.00 per +0.1 [-0.43, 0.43],
#     and 0.10 [-0.26, 0.46] without the popularity-0 songs. In Figure 3 the
#     groups above 0.5 all sit between 35.6 and 35.9. So popularity rises with
#     danceability up to about 0.5-0.6 and then levels off. The small drop at
#     the end of the red curve comes from the shape of a quadratic model.
# (3) The slope differs across genres (F = 10.89, df = 112, p < 0.001). It is
#     clearly positive in 29 genres (e.g. classical, +3.19), clearly negative
#     in 17 (e.g. hip-hop, -2.42) and unclear in 67 (e.g. rock and dance).
#     The gain in fit is small: R-squared goes from 0.396 to 0.405.
# 中文：控制曲風後，熱門度隨舞感上升，約 0.5-0.6 之後趨於平緩，沒有明顯下降。
#       不同曲風的斜率顯著不同，但多解釋的部分不大。
# 註：第 2 節的 HC1 警告是因為有些曲風只有一首舞感 0.7 以上的歌，不影響舞感的係數。
