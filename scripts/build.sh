#!/usr/bin/env bash
# Build figures into build/, mirroring the source layout.
#
#   scripts/build.sh                                  # every figure in the repo
#   scripts/build.sh kwm/website/predict_step.tex     # just these files
#
# Each figure gives build/<path>/<name>.pdf. Single-page figures also get .svg
# (for the web) and .png (for quick previews). Multi-page documents such as
# slide decks only get the PDF.
#
# A figure is any .tex file outside style/ and build/ that contains \documentclass.
# Needs: latexmk, pdflatex, and poppler-utils (pdftocairo, pdfinfo).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export TEXINPUTS="$root/style//:${TEXINPUTS:-}"   # trailing colon keeps TeX's defaults
out="$root/build"

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  mapfile -t files < <(find . -name '*.tex' -not -path './style/*' -not -path './build/*' \
                         -not -path './.git/*' -print0 \
                       | xargs -0 grep -l '\\documentclass' | sed 's|^\./||' | sort)
fi

if [ "${#files[@]}" -eq 0 ]; then
  echo "No figures found."; exit 0
fi

failed=()
for f in "${files[@]}"; do
  f="${f#./}"
  name="$(basename "$f" .tex)"
  dir="$out/$(dirname "$f")"
  mkdir -p "$dir"
  echo "==> $f"
  if ! latexmk -pdf -interaction=nonstopmode -halt-on-error -silent \
         -auxdir="$out/.aux/$(dirname "$f")" \
         -outdir="$dir" "$f" >/dev/null; then
    echo "    FAILED, see build/.aux/$(dirname "$f")/$name.log"
    failed+=("$f")
    continue
  fi
  pdf="$dir/$name.pdf"
  pages="$(pdfinfo "$pdf" | awk '/^Pages:/ {print $2}')"
  if [ "$pages" = "1" ]; then
    pdftocairo -svg "$pdf" "$dir/$name.svg"
    pdftocairo -png -r 200 -singlefile "$pdf" "$dir/$name"
  fi
done

# A simple index page for GitHub Pages: every SVG, then every multi-page PDF.
{
  echo '<!DOCTYPE html><html><head><meta charset="utf-8"><title>technical-media</title>'
  echo '<style>body{font-family:sans-serif;max-width:900px;margin:2em auto;padding:0 1em}'
  echo 'figure{margin:2em 0}img{max-width:100%;border:1px solid #eee}</style></head><body>'
  echo '<h1>technical-media</h1>'
  (cd "$out" && find . -name '*.svg' | sed 's|^\./||' | sort) | while read -r p; do
    echo "<figure><a href=\"$p\"><img src=\"$p\" alt=\"$p\"></a><figcaption>$p</figcaption></figure>"
  done
  (cd "$out" && find . -name '*.pdf' | sed 's|^\./||' | sort) | while read -r p; do
    [ -e "$out/${p%.pdf}.svg" ] || echo "<p><a href=\"$p\">$p</a></p>"
  done
  echo '</body></html>'
} > "$out/index.html"

if [ "${#failed[@]}" -gt 0 ]; then
  printf 'Failed: %s\n' "${failed[@]}"
  exit 1
fi
echo "Done: ${#files[@]} file(s) in build/"
