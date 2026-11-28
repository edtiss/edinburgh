# Edinburgh Data Arsenal

Data to support campaigns across Edinburgh, by **@edtiss**: roads, walking, cycling, commuting, housing and more,
with the R code behind every chart. Live site: <https://edtiss.github.io/edinburgh-analysis/>

## What's where

| Path | What it is |
|---|---|
| `index.qmd`, `about.qmd` | Home and About pages |
| `projects/<name>/index.qmd`, `map.qmd` | Each project has an Analysis page and an interactive Map page. Small data in `data/`, the full pipeline in `pipeline/` |
| `R/edtiss_style.R` | The chart theme and palettes the charts use: `theme_edtiss()`, `edtiss_caption()`, `save_edtiss()` |
| `R/site.R` | Page furniture shared by project pages: Analysis/Map tabs and the Also-published box |
| `R/edmap.R` | Interactive maps: `edmap_write()` makes `maps/<name>.json` + `.html`, `edmap_embed()` puts one on a page |
| `assets/edmap/` | The map engine (JavaScript and CSS), shared by every map |
| `assets/edtiss.scss` | Site look: Inter, JCO colours |
| `fonts/Inter/` | Chart font, loaded by `edtiss_style.R` |
| `docs/` | The built site. GitHub Pages serves this folder. Don't edit it by hand |
| `_freeze/` | Saved results of the R code, so pages only re-run when their code changes |

## Build and publish (Windows, RStudio)

One-off setup:

1. Install [Quarto](https://quarto.org/docs/get-started/) and, in R,
   `install.packages(c("data.table", "ggplot2", "scales", "jsonlite", "htmltools", "ragg", "systemfonts", "svglite", "sf"))`.
2. On GitHub: repository **Settings > Pages > Build and deployment**: *Deploy from a branch*, branch `main`, folder `/docs`.

Each time:

1. Open `edinburgh-analysis.Rproj` in RStudio.
2. In the Terminal tab: `quarto preview` to see the site locally, or `quarto render` to build it into `docs/`.
3. Commit everything (including `docs/` and `_freeze/`) and push. The site updates a minute later.

## Adding a project

1. Make `projects/<name>/index.qmd` (copy an existing one). Put the front matter
   (`title`, `subtitle`, `date`, `categories`, `image`, `description`) at the top, and add the project to the navbar in `_quarto.yml`.
2. Charts: `source("R/edtiss_style.R")` and use `theme_edtiss()`. Show each chart with `edtiss_plot(p)` in a chunk with
   `#| renderings: [light, dark]`, so it follows the site's light/dark switch. Paths are from the site root, e.g. `projects/<name>/data/x.csv`.
3. Maps: `source("R/edmap.R")`, then `edmap_write("<name>", ...)` and `edmap_embed("<name>")`.
4. Keep raw data out of the repo (see `.gitignore`); commit only the small tables a page reads. Never commit keys or `.secrets`.

## Licences

Code: MIT (`LICENSE`). Text and charts: CC BY 4.0. Data: as credited on each page. Inter font: SIL OFL.
