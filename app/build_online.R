# Group 13 - Build the online version of the app (runs in the browser, no R needed)
# Run from the project root: source("app/build_online.R")  -> writes app-online/
# The interface and calculations are copied from app/app.R. Only the data step
# differs: the slopes of the 113 genres are computed here, so the page opens faster.
# Needs the package shinylive.
library(here)

code  <- readLines(here("app", "app.R"), encoding = "UTF-8")
start <- grep("^# ---- Interface", code)

# Run the data section of app.R to get songs, genre_slopes and overall_within
env <- new.env()
owd <- setwd(here())
eval(parse(text = code[seq_len(start - 1)]), env)
setwd(owd)

build <- file.path(tempdir(), "app-online")
unlink(build, recursive = TRUE)
dir.create(build)
saveRDS(list(songs = as.data.frame(env$songs[c("track_name", "artists", "track_genre",
                                               "popularity", "danceability", "dance10")]),
             genre_slopes   = as.data.frame(env$genre_slopes),
             overall_within = env$overall_within),
        file.path(build, "app_data.rds"))

# slope_of() is taken from app.R as it is
from <- grep("^slope_of <- function", code)
to   <- from + which(code[from:length(code)] == "}")[1] - 1
writeLines(c("# Made by app/build_online.R from app/app.R. Do not edit by hand.",
             "library(shiny)", "library(bslib)", "library(dplyr)", "library(ggplot2)",
             "library(sandwich)", "",
             'app_data <- readRDS("app_data.rds")',
             "songs <- app_data$songs",
             "genre_slopes <- app_data$genre_slopes",
             "overall_within <- app_data$overall_within",
             "genres <- sort(unique(songs$track_genre))", "",
             code[from:to], "",
             code[start:length(code)]),
           file.path(build, "app.R"), useBytes = TRUE)

# wasm_packages = FALSE: the browser downloads the R packages when the page opens,
# so they do not have to be stored in this repository
shinylive::export(build, here("app-online"), wasm_packages = FALSE,
                  template_params = list(title = "Danceability and popularity by genre | Group 13"))
