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

**Final report:** [`report/final_report.pdf`](report/final_report.pdf) · [web version](https://michaelchm0910.github.io/pba-project-group-13/report/final_report.html) (source: `report/final_report.qmd`).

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
presentation/                      A1 poster (PDF, PPTX), live demo script, demo video (MP4, 2:05) and poster figures for the showcase
proposal/                          Milestone 2 proposal (English) and team plan (English/Chinese)
```

To reproduce: open the project in RStudio, run `R/01_get_data.R` (or skip it:
the cleaned file is already in `data/`), then render `report/final_report.qmd`
(about 3-4 minutes, mostly the bootstrap). The scripts in `analysis/` can be run
on their own.
Packages: `tidyverse`, `here`, `sandwich`, `fixest`, `ggrepel`, `knitr`
(plus `modelsummary` for `analysis/03_milestone4_analysis.R` and `shiny`, `bslib` for `app/`).

To open the app: `shiny::runApp("app")` in the RStudio console.

## How to Contribute (for team members)

1. Accept the collaborator invitation sent to your GitHub email.
2. In RStudio: **File > New Project > Version Control > Git**, paste
   `https://github.com/MichaelCHM0910/pba-project-group-13.git`,
   choose a folder that is **not** synced (e.g. `C:\projects`), and click **Create Project**.
3. Open `README.md` and add your name under **Team Members**.
4. In the **Git** tab: check `README.md` → **Commit** → message such as `Add my name to README` → **Commit**.
5. Click **Pull** (blue down arrow) first, then **Push** (green up arrow).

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
