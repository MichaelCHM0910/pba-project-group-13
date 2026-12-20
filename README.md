# pba-project-group-13

PBA Fall 2026 Final Project - **Group 13**

## Team Members

- 張宏敏 (Team Leader, [@MichaelCHM0910](https://github.com/MichaelCHM0910))
- 陳禹之 ([@yvette50hs-gif](https://github.com/yvette50hs-gif))
- 卓妤薪 ([@minnyx05](https://github.com/minnyx05))
- 黃湘琴 ([@Chelsy114006474](https://github.com/Chelsy114006474))
- 薛函書 ([@vera0051206-ctrl](https://github.com/vera0051206-ctrl))

## Topic

**What makes a song popular?** Is a song's danceability associated with its
popularity on Spotify, and does the association hold among songs of the same genre?

## Start Here

| What | Where |
|---|---|
| Project website | [michaelchm0910.github.io/pba-project-group-13](https://michaelchm0910.github.io/pba-project-group-13/) |
| Final report | [PDF](report/final_report.pdf) · [web version](https://michaelchm0910.github.io/pba-project-group-13/report/final_report.html) · [source](report/final_report.qmd) |
| Showcase poster (A1) | [PDF](presentation/Group13_Poster_A1_EN_short.pdf) · [PPTX](presentation/Group13_Poster_A1_EN_short.pptx) |
| Demo video (2:05) | [watch on the website](https://michaelchm0910.github.io/pba-project-group-13/#demo) · [MP4](presentation/Group13_demo_video.mp4) · [short app clip (1:02)](presentation/Group13_app_clip.mp4) |
| Live demo code | [`presentation/live_demo.R`](presentation/live_demo.R) |
| Interactive app | [open in the browser](https://michaelchm0910.github.io/pba-project-group-13/app-online/) (no R needed, about 40 seconds to open) · [`app/app.R`](app/app.R): run `shiny::runApp("app")` |

## Key Findings

- Across all 81,344 songs, a song that is 0.1 more danceable is about **1.05 points** more popular (0-100 scale).
- Comparing songs **within the same genre**, the gap shrinks to **0.33 points** (95% CI 0.24-0.40): most of the raw pattern comes from genre.
- The gap is about the same **within the same artist** (0.35) and after controlling for **all other audio features** (0.31).
- Popularity rises with danceability up to about 0.5-0.6 and then **levels off**; the slope differs by genre (positive in 29 genres, negative in 17).
- Genre (R-squared 0.40) and artist (0.76) explain far more than danceability (0.009). The results are associations, not causal effects.

## Project Structure

```
R/01_get_data.R                    download raw data -> data/spotify_tracks_clean.csv
data/spotify_tracks_clean.csv      cleaned data, one row per song (81,344 songs)
data/codebook.md                   variable table (name, meaning, unit)
report/final_report.qmd            FINAL REPORT: computes every table and figure (renders to PDF and HTML)
analysis/01_data_check.qmd         data check + first pass of Step 1 and Step 2
analysis/02_milestone3_figures.qmd Milestone 3: two figures + write-up (renders to PDF)
analysis/03_milestone4.qmd         Milestone 4: regression table + write-up (renders to PDF)
analysis/03_milestone4_analysis.R  Milestone 4 models as a plain R script
analysis/04_extensions.R           curved shape (quadratic + bins), danceability x genre interaction, Figure 3
analysis/05_audio_controls.R       danceability with all audio features in the data as controls, Figure 4
analysis/06_followups.R            slope in each genre (Figure 5), within-artist comparison, HC1/HC2/HC3
figures/                           saved figures (PNG)
app/app.R                          interactive Shiny app for the showcase (explore any genre)
app/build_online.R                 builds the online version of the app (Shinylive) -> app-online/
app-online/                        online version of the app (generated, do not edit by hand)
presentation/                      showcase: A1 poster (PDF, PPTX), demo videos and live demo script
presentation/make_poster_figures.R large-text figures for the poster -> presentation/poster_figures/
proposal/                          Milestone 2 proposal (English) and team plan (English/Chinese)
index.html                         project website (GitHub Pages)
```

## Reproduce the Results

1. Install the packages (once):

   ```r
   install.packages(c("tidyverse", "here", "sandwich", "fixest", "ggrepel", "knitr",
                      "modelsummary", "shiny", "bslib"))
   ```

2. Open `pba-project-group-13.Rproj` in RStudio. The cleaned data is already in `data/`.
   To rebuild it from the raw file, run `R/01_get_data.R` (needs internet).
3. Render `report/final_report.qmd`. PDF and HTML together take about 5-6 minutes,
   mostly the bootstrap. The PDF needs LaTeX (XeLaTeX) and the Microsoft JhengHei font;
   without them, run `quarto render report/final_report.qmd --to html`.

The scripts in `analysis/` can be run on their own, and `shiny::runApp("app")` opens the app.

## Data

The raw data is the Spotify Tracks Dataset by Maharshi Pandya (114,000 rows):

- Hugging Face: <https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset>
- Kaggle: <https://www.kaggle.com/datasets/maharshipandya/-spotify-tracks-dataset>

`R/01_get_data.R` downloads it from Hugging Face automatically. Large raw data files
are kept out of the repository (`data/raw/` is git-ignored).

## Use of AI Tools

Following the course policy, we disclose that we used Claude (Anthropic) as an
assistant. The team chose the topic, agreed on the question, the hypotheses and
the data, gave the direction for each milestone, decided which analyses to run
and report, and wrote the first version of the Milestone 3 figures, the
Milestone 4 analysis and the follow-up models (see the commit authors). We used
Claude to comment on our drafts, to debug and revise our R code, and to help
combine the milestones into the final report. It also wrote part of the code
(duplicate removal, bootstrap intervals, follow-up checks, the Shiny app) and
drafted the proposal and the final report from our direction and results. The
team checked and revised the text. All numbers are computed by the code in this
repository. See the appendix of the final report.

## How to Contribute (for team members)

1. Accept the collaborator invitation sent to your GitHub email.
2. In RStudio: **File > New Project > Version Control > Git**, paste
   `https://github.com/MichaelCHM0910/pba-project-group-13.git`,
   choose a folder that is **not** synced (e.g. `C:\projects`), and click **Create Project**.
3. Click **Pull** (blue down arrow) before you start working.
4. After editing, in the **Git** tab: check the changed files → **Commit** → write a short message → **Commit**.
5. **Pull** again, then **Push** (green up arrow).
