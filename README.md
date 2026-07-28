# Field Manual

Source for a pocket-style bar and restaurant field guide: color-tab cocktail recipes, technique and reference sheets, and opening/closing checklists. Content is plain Markdown (one file per printed page) so recipes and procedures stay easy to edit, diff in git, and rebuild to PDF for the line.

Each file in `pages/` maps to one physical page; `build.sh` assembles them and runs Pandoc + pdfLaTeX.

## Requirements

- [Pandoc](https://pandoc.org/)
- A TeX distribution with `pdflatex` (e.g. TeX Live)

## Build

```bash
./build.sh
```

Outputs `Field-Manual.pdf` and updates `combined.md`. Build artifacts `_assembled.md` and `build.log` are gitignored.

## Cocktail tab pages

Color-tab recipes use a fixed two-column card layout. After editing recipe text in bulk, regenerate layout:

```bash
python3 scripts/render_cocktail_tabs.py
./build.sh
```

## Layout

- `pages/` — page source (sorted `NN-name.md`)
- `latex/header.tex` — shared PDF preamble (geometry, recipe-card macros)
- `AGENTS.md` — editing rules for contributors and automation
