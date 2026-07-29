# Field Manual

Source for a pocket-style bar and restaurant field guide: color-tab cocktail recipes, technique and reference sheets, and opening/closing checklists. Content is plain Markdown (one file per printed page) so recipes and procedures stay easy to edit, diff in git, and rebuild to PDF for the line.

Each file in `pages/` maps to one physical page; `build.sh` assembles them and runs Pandoc + pdfLaTeX. **PDF is the canonical print artifact.** Optional Pandoc exports (docx, html, and others) are for editing and sharing; LaTeX two-column recipe-card layout does not transfer to those formats.

## Requirements

- [Pandoc](https://pandoc.org/)
- A TeX distribution with `pdflatex` (e.g. TeX Live) — required for PDF

## Build

```bash
./build.sh
```

Outputs `Field-Manual.pdf` and updates `combined.md`. Build artifacts `_assembled.md` and `build.log` are gitignored.

### Optional exports

```bash
./build.sh docx          # Word (.docx) — open in Word, Google Docs, LibreOffice
./build.sh html odt rtf  # one or more formats
./build.sh pdf docx      # PDF plus Word
./build.sh all           # PDF plus docx, odt, rtf, html, epub
./build.sh --help
```

Outputs are named `Field-Manual.<ext>` and are gitignored. Non-PDF builds skip LaTeX page-overflow checks.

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
