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
Milestone 2 proposal: [`proposal/`](proposal/) (a first version; the team can still revise it).

## Project Structure

```
R/01_get_data.R                    download raw data -> data/spotify_tracks_clean.csv
data/spotify_tracks_clean.csv      cleaned data, one row per song (81,344 songs)
data/codebook.md                   variable table (name, meaning, unit)
analysis/01_data_check.qmd         data check + first pass of Step 1 and Step 2
analysis/02_milestone3_figures.qmd Milestone 3: two figures + write-up (renders to PDF)
analysis/03_milestone4.qmd         Milestone 4: regression table + write-up (renders to PDF)
analysis/03_milestone4_analysis.R  Milestone 4 models as a plain R script
analysis/04_extensions.R           curved shape (quadratic + bins), danceability x genre interaction, Figure 3
analysis/05_audio_controls.R       danceability with all audio features in the data as controls, Figure 4
figures/                           saved figures (PNG)
proposal/                          Milestone 2 proposal (English) and team plan (English/Chinese)
```

To reproduce: open the project in RStudio, run `R/01_get_data.R` (or skip it:
the cleaned file is already in `data/`), then render the files in `analysis/`.
Packages: `tidyverse`, `here`, `sandwich`, `knitr` (and `modelsummary` for `analysis/03_milestone4_analysis.R`).

## How to Contribute (for team members)

1. Accept the collaborator invitation sent to your GitHub email.
2. In RStudio: **File > New Project > Version Control > Git**, paste
   `https://github.com/MichaelCHM0910/pba-project-group-13.git`,
   choose a folder that is **not** synced (e.g. `C:\projects`), and click **Create Project**.
3. Open `README.md` and add your name under **Team Members**.
4. In the **Git** tab: check `README.md` → **Commit** → message such as `Add my name to README` → **Commit**.
5. Click **Pull** (blue down arrow) first, then **Push** (green up arrow).

## Data

Large raw data files are kept out of the repository (`data/raw/` is git-ignored).
