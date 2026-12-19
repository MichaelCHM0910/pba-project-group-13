# Group 13 - Extensions: squared danceability term, danceability x genre interaction
library(tidyverse)
library(here)
library(sandwich)   # robust SEs (HC1), same as Milestone 4

songs <- read_csv(here("data", "spotify_tracks_clean.csv"), show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)   # coefficient = popularity points per +0.1 danceability
songs_nz <- songs |> filter(popularity > 0)   # for the robustness check: drop songs with popularity 0

# Coefficient table: estimate, robust SE and t value (only the variables in vars)
robust_table <- function(m, vars) {
  se <- sqrt(diag(vcovHC(m, type = "HC1")))[vars]
  tibble(term = vars, estimate = unname(coef(m)[vars]), se = unname(se)) |>
    mutate(t = estimate / se,
           ci_low = estimate - 1.96 * se, ci_high = estimate + 1.96 * se)
}

# 1. Squared term: is the relationship a straight line or a curve?
quad_terms <- c("dance10", "I(dance10^2)")
m_quad    <- lm(popularity ~ dance10 + I(dance10^2) + factor(track_genre), data = songs)
m_quad_nz <- update(m_quad, data = songs_nz)
robust_table(m_quad, quad_terms)
robust_table(m_quad_nz, quad_terms)

# 2. Does popularity really fall for very danceable songs?
# A significant squared term only says the line is curved, not that it falls, so check the upper end:
# (a) use only songs with danceability above 0.7, rerun danceability + genre: is the slope negative?
m_high    <- lm(popularity ~ dance10 + factor(track_genre),
                data = filter(songs, danceability >= 0.7))
m_high_nz <- lm(popularity ~ dance10 + factor(track_genre),
                data = filter(songs_nz, danceability >= 0.7))
robust_table(m_high, "dance10")
robust_table(m_high_nz, "dance10")

# (b) put danceability into bins (no shape assumed) and compare popularity, controlling for genre
songs <- songs |>
  mutate(dance_bin = cut(danceability, breaks = c(0, seq(0.2, 1, by = 0.1)),
                         include.lowest = TRUE))
m_bin <- lm(popularity ~ dance_bin + factor(track_genre), data = songs)

# 3. Interaction: does the slope differ by genre?
m2    <- lm(popularity ~ dance10 + factor(track_genre), data = songs)
m_int <- lm(popularity ~ dance10 * factor(track_genre), data = songs)
anova(m2, m_int)   # small p-value -> the slope does differ by genre

# The slope in each genre
genre_slopes <- songs |>
  group_by(track_genre) |>
  group_modify(~ robust_table(lm(popularity ~ dance10, data = .x), "dance10")) |>
  ungroup()
genre_slopes |>
  filter(track_genre %in% c("pop", "dance", "hip-hop", "classical", "ambient", "rock"))
genre_slopes |>
  summarise(positive = sum(ci_low > 0), negative = sum(ci_high < 0),
            unclear = sum(ci_low <= 0 & ci_high >= 0))

# 4. Figure: popularity after controlling for genre (curve = squared-term model, points = bins, 95% CI)
# Curve and points are both centred on the average popularity of all songs, so they can share one plot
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
share     <- as.numeric(prop.table(table(songs$dance_bin)))   # share of songs in each bin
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
# Note: the HC1 warning in section 2 appears because some genres have only one song above 0.7; it does not affect the danceability coefficient.
