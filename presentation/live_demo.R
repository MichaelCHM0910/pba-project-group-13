# Group 13 - Showcase 現場 demo（12/21）
# 用法：在 RStudio 打開這個檔案，一段一段用 Ctrl+Enter 執行（不要整份 Source）。
# 每一段都在幾秒內跑完；最慢的是第 3 段畫圖（約 5 秒）。
# 事前：先整份跑過一次，確認套件都已安裝、資料讀得到。

# ---- 0. 套件 -----------------------------------------------------------------
library(tidyverse)
library(here)
library(sandwich)   # robust 標準誤
library(fixest)     # 藝人固定效果

# ---- 1. 資料：一列 = 一首歌 ----------------------------------------------------
songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)          # 係數 = 舞感 +0.1 時熱門度變幾分
nrow(songs)                                    # 81,344 首歌
n_distinct(songs$track_genre)                  # 113 個曲風
songs |> select(track_name, artists, track_genre, popularity, danceability) |> slice(1:5)

# 為什麼要清理：同一首歌在原始資料出現很多次（合輯版本熱門度常是 0）
raw_path <- here("data", "raw", "spotify_tracks.csv")
if (file.exists(raw_path)) {
  read_csv(raw_path, show_col_types = FALSE, name_repair = "unique_quiet") |>
    filter(track_name == "Thunder", artists == "Imagine Dragons") |>
    select(track_name, album_name, track_genre, popularity)
}
songs |> filter(track_name == "Thunder", artists == "Imagine Dragons") |>
  select(track_name, album_name, track_genre, popularity)   # 清理後只留一列

# ---- 2. 主要結果：全部歌 vs. 同曲風內比較 ---------------------------------------
m1 <- lm(popularity ~ dance10, data = songs)                         # 全部歌
m2 <- lm(popularity ~ dance10 + factor(track_genre), data = songs)  # 同曲風內
c(all_songs = coef(m1)["dance10"], within_genre = coef(m2)["dance10"])  # 1.05 → 0.33
sqrt(vcovHC(m2, type = "HC2")["dance10", "dance10"])                # robust SE ≈ 0.04
c(r2_dance_only = summary(m1)$r.squared, r2_with_genre = summary(m2)$r.squared)

# ---- 3. 圖：原始資料 ------------------------------------------------------------
ggplot(songs, aes(danceability, popularity)) +
  geom_point(alpha = 0.04, size = 0.5) +
  geom_smooth(method = "gam", formula = y ~ s(x, bs = "cs"), colour = "red") +
  labs(x = "Danceability", y = "Popularity (0-100)") +
  theme_minimal(base_size = 16)

# ---- 4. Bootstrap 95% CI（現場用 100 次示範；報告用 500 次）----------------------
slope_within <- function(d) {                  # 曲風內去平均 = 加曲風虛擬變數的斜率
  x <- d$dance10    - ave(d$dance10,    d$track_genre)
  y <- d$popularity - ave(d$popularity, d$track_genre)
  sum(x * y) / sum(x * x)
}
set.seed(13)
boot <- replicate(100, slope_within(songs[sample(nrow(songs), replace = TRUE), ]))
quantile(boot, c(0.025, 0.975))                # 約 [0.25, 0.40]

# ---- 5. 曲風之間斜率不同 ---------------------------------------------------------
for (g in c("classical", "pop", "hip-hop")) {
  m <- lm(popularity ~ dance10, data = filter(songs, track_genre == g))
  cat(sprintf("%-10s slope per +0.1 = %+.2f\n", g, coef(m)["dance10"]))
}

# ---- 6. 同一位藝人的歌互相比較（排除「藝人有名」的解釋）---------------------------
feols(popularity ~ dance10 | artists + track_genre, data = songs, cluster = ~artists)
# 結果約 0.35，和同曲風內的 0.33 差不多

# ---- 7. 互動 app -----------------------------------------------------------------
shiny::runApp(here("app"))
