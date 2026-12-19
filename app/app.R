# Group 13 - Interactive app for the showcase
# To open: type shiny::runApp("app") in the RStudio console
# Pick a genre -> see its scatter plot, its danceability slope (with 95% CI),
#       where it ranks among the 113 genres, and its most popular songs.
library(shiny)
library(bslib)
library(tidyverse)
library(sandwich)

# ---- Data (runs once when the app starts) ------------------------------------
data_path <- if (file.exists("../data/spotify_tracks_clean.csv")) {
  "../data/spotify_tracks_clean.csv"          # when run from the app/ folder
} else {
  "data/spotify_tracks_clean.csv"             # when run from the project root
}
songs <- read_csv(data_path, show_col_types = FALSE) |>
  mutate(dance10 = danceability * 10)

# Slope in each genre (popularity points per +0.1 danceability), HC2 robust SE
slope_of <- function(d) {
  m  <- lm(popularity ~ dance10, data = d)
  se <- sqrt(vcovHC(m, type = "HC2")["dance10", "dance10"])
  tibble(estimate = coef(m)[["dance10"]], se = se,
         ci_low = estimate - 1.96 * se, ci_high = estimate + 1.96 * se)
}
genre_slopes <- songs |>
  group_by(track_genre) |>
  group_modify(~ slope_of(.x)) |>
  ungroup() |>
  mutate(rank = rank(estimate, ties.method = "first"),
         sign = case_when(ci_low > 0  ~ "Clearly positive",
                          ci_high < 0 ~ "Clearly negative",
                          TRUE        ~ "Unclear"))
overall_within <- coef(lm(popularity ~ dance10 + factor(track_genre), data = songs))[["dance10"]]
genres <- sort(unique(songs$track_genre))

# ---- Interface ---------------------------------------------------------------
ui <- page_sidebar(
  title = "Does danceability make a song popular? Explore by genre",
  theme = bs_theme(bootswatch = "flatly", base_font_size = "1.05rem"),
  sidebar = sidebar(
    selectInput("genre", "Genre", choices = c("All genres", genres), selected = "pop"),
    checkboxInput("drop0", "Drop songs with popularity 0", FALSE),
    hr(),
    helpText("Slope = popularity points for a song that is 0.1 more danceable.",
             "Within genre (all 113 genres together) the slope is",
             sprintf("%.2f.", overall_within)),
    helpText("Data: Spotify Tracks Dataset, 81,344 songs (one row per song).")
  ),
  layout_columns(
    value_box("Songs", textOutput("n_songs")),
    value_box("Slope per +0.1 danceability", textOutput("slope"),
              p(textOutput("ci", inline = TRUE))),
    value_box("Rank among 113 genres", textOutput("rank"),
              p("1 = most negative slope"))
  ),
  layout_columns(
    card(card_header("Danceability and popularity"), plotOutput("scatter")),
    card(card_header("Where this genre sits among all 113 genres"), plotOutput("ranks")),
    col_widths = c(6, 6)
  ),
  card(card_header("Most popular songs in this genre"), tableOutput("top"))
)

# ---- Calculations ------------------------------------------------------------
server <- function(input, output, session) {
  selected <- reactive({
    d <- if (input$genre == "All genres") songs else filter(songs, track_genre == input$genre)
    if (input$drop0) d <- filter(d, popularity > 0)
    d
  })
  fit <- reactive(slope_of(selected()))

  output$n_songs <- renderText(format(nrow(selected()), big.mark = ","))
  output$slope   <- renderText(sprintf("%+.2f", fit()$estimate))
  output$ci      <- renderText(sprintf("95%% CI [%.2f, %.2f]", fit()$ci_low, fit()$ci_high))
  output$rank    <- renderText({
    if (input$genre == "All genres") "-" else
      genre_slopes$rank[genre_slopes$track_genre == input$genre]
  })

  output$scatter <- renderPlot({
    ggplot(selected(), aes(danceability, popularity)) +
      geom_point(alpha = if (input$genre == "All genres") 0.03 else 0.35, size = 1) +
      geom_smooth(method = "lm", formula = y ~ x, colour = "red", linewidth = 1.2) +
      scale_x_continuous(limits = c(0, 1)) +
      labs(x = "Danceability (0-1)", y = "Popularity (0-100)",
           subtitle = "Red line = linear fit with 95% CI") +
      theme_minimal(base_size = 15)
  })

  output$ranks <- renderPlot({
    ggplot(genre_slopes, aes(rank, estimate)) +
      geom_hline(yintercept = 0, colour = "grey40") +
      geom_pointrange(aes(ymin = ci_low, ymax = ci_high, colour = sign),
                      size = 0.15, linewidth = 0.4) +
      geom_pointrange(data = filter(genre_slopes, track_genre == input$genre),
                      aes(ymin = ci_low, ymax = ci_high), colour = "black",
                      size = 0.9, linewidth = 1.4) +
      geom_label(data = filter(genre_slopes, track_genre == input$genre),
                 aes(label = track_genre), vjust = -0.6, size = 5) +
      scale_colour_manual(values = c("Clearly positive" = "#1b7837",
                                     "Clearly negative" = "#c51b7d",
                                     "Unclear" = "grey65")) +
      labs(x = "Genres, ordered by slope", y = "Slope per +0.1 danceability",
           colour = NULL) +
      theme_minimal(base_size = 15) +
      theme(legend.position = "top", axis.text.x = element_blank(),
            panel.grid.major.x = element_blank(), panel.grid.minor.x = element_blank())
  })

  output$top <- renderTable({
    selected() |>
      arrange(desc(popularity)) |>
      head(8) |>
      transmute(Song = track_name, Artists = artists, Genre = track_genre,
                Popularity = as.integer(popularity), Danceability = sprintf("%.2f", danceability))
  })
}

shinyApp(ui, server)
