#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

PAGES_DIR="pages"
OUT_PDF="West-5-Field-Manual.pdf"
ASSEMBLED="_assembled.md"
LOG="build.log"

if [[ ! -d "$PAGES_DIR" ]]; then
  echo "Missing $PAGES_DIR/" >&2
  exit 1
fi

mapfile -t PAGE_FILES < <(find "$PAGES_DIR" -maxdepth 1 -name '*.md' | sort)

if [[ ${#PAGE_FILES[@]} -eq 0 ]]; then
  echo "No page files in $PAGES_DIR/" >&2
  exit 1
fi

{
  cat "${PAGE_FILES[0]}"
  for ((i = 1; i < ${#PAGE_FILES[@]}; i++)); do
    printf '\n\\newpage\n\n'
    cat "${PAGE_FILES[$i]}"
  done
} >"$ASSEMBLED"

: >"$LOG"
if ! pandoc "$ASSEMBLED" \
  --from markdown \
  --to pdf \
  --output "$OUT_PDF" \
  --pdf-engine=pdflatex \
  --include-in-header=latex/header.tex \
  --pdf-engine-opt=-interaction=nonstopmode \
  --pdf-engine-opt=-file-line-error \
  2>"$LOG"; then
  echo "Pandoc/LaTeX failed. See $LOG" >&2
  tail -40 "$LOG" >&2
  exit 1
fi

OVERFULL_VBOX=$(grep -c 'Overfull \\vbox' "$LOG" || true)
OVERFULL_HBOX=$(grep -c 'Overfull \\hbox' "$LOG" || true)

echo "Built $OUT_PDF"
echo "Overfull vbox (page overflow): $OVERFULL_VBOX"
echo "Overfull hbox (line overflow): $OVERFULL_HBOX"

if [[ "$OVERFULL_VBOX" -gt 0 ]]; then
  echo "--- Overfull \\vbox details ---" >&2
  grep 'Overfull \\vbox' "$LOG" >&2 || true
  exit 2
fi

PDF_PAGES=$(pdfinfo "$OUT_PDF" | awk '/^Pages:/ {print $2}')
if [[ "$PDF_PAGES" -ne "${#PAGE_FILES[@]}" ]]; then
  echo "Page count mismatch: ${#PAGE_FILES[@]} source pages, $PDF_PAGES PDF pages" >&2
  exit 3
fi

cp "$ASSEMBLED" combined.md

echo "Source pages: ${#PAGE_FILES[@]} (matches PDF)"

exit 0
