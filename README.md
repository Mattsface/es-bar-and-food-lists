# West 5 Field Manual

Source content lives in `pages/` — one Markdown file per printed page.

Color-tab cocktail pages use fixed-width recipe cards (two columns, four cards per page). To regenerate card layout after bulk edits, run:

```bash
python3 scripts/render_cocktail_tabs.py
```

```bash
./build.sh
```

Produces `West-5-Field-Manual.pdf` and refreshes `combined.md` from the page files.
