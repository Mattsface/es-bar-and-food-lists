#!/usr/bin/env bash
# Field Manual build script.
#
# Default (./build.sh): PDF only — Pandoc + pdfLaTeX with overfull-box and
# 1:1 page-count checks. PDF remains the canonical print artifact.
#
# Optional targets (./build.sh docx html … | all): Pandoc exports for editing
# and sharing. LaTeX-only recipe-card layout is skipped in those formats, so
# they are linear/readable rather than pocket-print. Unknown names error out.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

PAGES_DIR="pages"
ASSEMBLED="_assembled.md"
LOG="build.log"
OUT_BASENAME="Field-Manual"

# Populated by assemble_manual
PAGE_FILES=()

usage() {
  cat <<'EOF'
Usage: ./build.sh [TARGET ...]

With no arguments, builds PDF only (strict print validation).

Targets:
  pdf     Field-Manual.pdf  (pdflatex; overfull + page-count checks)
  docx    Field-Manual.docx (Word / Google Docs / LibreOffice)
  odt     Field-Manual.odt
  rtf     Field-Manual.rtf
  html    Field-Manual.html
  epub    Field-Manual.epub
  all     PDF plus every optional format above

Examples:
  ./build.sh
  ./build.sh docx
  ./build.sh pdf docx html
  ./build.sh all

Note: Cocktail two-column cards use LaTeX raw blocks; they apply to PDF only.
Non-PDF exports are readable but linear. Prefer PDF for line printing.
EOF
}

assemble_manual() {
  if [[ ! -d "$PAGES_DIR" ]]; then
    echo "Missing $PAGES_DIR/" >&2
    exit 1
  fi

  mapfile -t PAGE_FILES < <(find "$PAGES_DIR" -maxdepth 1 -name '*.md' | sort)

  if [[ ${#PAGE_FILES[@]} -eq 0 ]]; then
    echo "No page files in $PAGES_DIR/" >&2
    exit 1
  fi

  # Between pages: LaTeX \newpage for PDF, plus format-specific raw breaks
  # (ignored by other writers) so docx/odt/html get page breaks too.
  {
    cat "${PAGE_FILES[0]}"
    for ((i = 1; i < ${#PAGE_FILES[@]}; i++)); do
      printf '\n'
      printf '\\newpage\n\n'
      cat <<'PAGEBREAK'
```{=openxml}
<w:p><w:r><w:br w:type="page"/></w:r></w:p>
```

```{=opendocument}
<text:p text:style-name="PageBreak"/>
```

```{=html}
<div style="page-break-after: always;"></div>
```

PAGEBREAK
      cat "${PAGE_FILES[$i]}"
    done
  } >"$ASSEMBLED"

  cp "$ASSEMBLED" combined.md
}

build_pdf() {
  : >"$LOG"
  if ! pandoc "$ASSEMBLED" \
    --from markdown \
    --to pdf \
    --output "${OUT_BASENAME}.pdf" \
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

  echo "Built ${OUT_BASENAME}.pdf"
  echo "Overfull vbox (page overflow): $OVERFULL_VBOX"
  echo "Overfull hbox (line overflow): $OVERFULL_HBOX"

  if [[ "$OVERFULL_VBOX" -gt 0 ]]; then
    echo "--- Overfull \\vbox details ---" >&2
    grep 'Overfull \\vbox' "$LOG" >&2 || true
    exit 2
  fi

  PDF_PAGES=$(pdfinfo "${OUT_BASENAME}.pdf" | awk '/^Pages:/ {print $2}')
  if [[ "$PDF_PAGES" -ne "${#PAGE_FILES[@]}" ]]; then
    echo "Page count mismatch: ${#PAGE_FILES[@]} source pages, $PDF_PAGES PDF pages" >&2
    exit 3
  fi

  echo "Source pages: ${#PAGE_FILES[@]} (matches PDF)"
}

build_docx() {
  if ! pandoc "$ASSEMBLED" \
    --from markdown \
    --to docx \
    --standalone \
    --output "${OUT_BASENAME}.docx"; then
    echo "Pandoc docx failed" >&2
    exit 1
  fi
  echo "Built ${OUT_BASENAME}.docx"
}

build_odt() {
  if ! pandoc "$ASSEMBLED" \
    --from markdown \
    --to odt \
    --standalone \
    --output "${OUT_BASENAME}.odt"; then
    echo "Pandoc odt failed" >&2
    exit 1
  fi
  echo "Built ${OUT_BASENAME}.odt"
}

build_rtf() {
  if ! pandoc "$ASSEMBLED" \
    --from markdown \
    --to rtf \
    --standalone \
    --output "${OUT_BASENAME}.rtf"; then
    echo "Pandoc rtf failed" >&2
    exit 1
  fi
  echo "Built ${OUT_BASENAME}.rtf"
}

build_html() {
  if ! pandoc "$ASSEMBLED" \
    --from markdown \
    --to html \
    --standalone \
    --metadata title="Field Manual" \
    --output "${OUT_BASENAME}.html"; then
    echo "Pandoc html failed" >&2
    exit 1
  fi
  echo "Built ${OUT_BASENAME}.html"
}

build_epub() {
  if ! pandoc "$ASSEMBLED" \
    --from markdown \
    --to epub \
    --standalone \
    --output "${OUT_BASENAME}.epub"; then
    echo "Pandoc epub failed" >&2
    exit 1
  fi
  echo "Built ${OUT_BASENAME}.epub"
}

build_target() {
  case "$1" in
    pdf) build_pdf ;;
    docx) build_docx ;;
    odt) build_odt ;;
    rtf) build_rtf ;;
    html) build_html ;;
    epub) build_epub ;;
    *)
      echo "Unknown target: $1" >&2
      echo "Run ./build.sh --help for usage." >&2
      exit 1
      ;;
  esac
}

main() {
  if [[ $# -gt 0 ]]; then
    case "$1" in
      -h|--help|help)
        usage
        exit 0
        ;;
    esac
  fi

  local -a targets=()
  if [[ $# -eq 0 ]]; then
    targets=(pdf)
  elif [[ $# -eq 1 && "$1" == all ]]; then
    targets=(pdf docx odt rtf html epub)
  else
    local arg
    for arg in "$@"; do
      case "$arg" in
        all)
          echo "'all' must be used alone (./build.sh all)" >&2
          exit 1
          ;;
        pdf|docx|odt|rtf|html|epub)
          targets+=("$arg")
          ;;
        *)
          echo "Unknown target: $arg" >&2
          echo "Run ./build.sh --help for usage." >&2
          exit 1
          ;;
      esac
    done
  fi

  assemble_manual

  local t
  for t in "${targets[@]}"; do
    build_target "$t"
  done

  exit 0
}

main "$@"
