#!/usr/bin/env bash
# Build figures. The renders go next to their source:
#
#   kwm/website/planning_rollout.tex  ->  kwm/website/planning_rollout.{pdf,svg,png}
#
#   scripts/build.sh                                  # every figure in the repo
#   scripts/build.sh kwm/website/planning_rollout.tex     # just these files
#
# Single-page figures get .pdf, .svg (for the web) and .png (for previews).
# Multi-page documents such as slide decks only get the PDF.
# LaTeX's working files go to build/.aux/, and build/site/ gets a copy of every
# render plus an index page, which CI publishes to GitHub Pages.
#
# Builds are reproducible (no dates or random IDs in the PDF), so rebuilding an
# unchanged figure gives identical files and git sees no change.
#
# A figure is any .tex file outside style/ and build/ that contains \documentclass.
# Needs: latexmk, pdflatex, and poppler-utils (pdftocairo, pdfinfo).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export TEXINPUTS="$root/style//:${TEXINPUTS:-}"   # trailing colon keeps TeX's defaults

find_figures() {
  find . -name '*.tex' -not -path './style/*' -not -path './build/*' -not -path './.git/*' -print0 \
    | xargs -0 grep -l '\\documentclass' | sed 's|^\./||' | sort
}

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  mapfile -t files < <(find_figures)
fi

if [ "${#files[@]}" -eq 0 ]; then
  echo "No figures found."; exit 0
fi

failed=()
for f in "${files[@]}"; do
  f="${f#./}"
  dir="$(dirname "$f")"
  name="$(basename "$f" .tex)"
  echo "==> $f"
  # \pdfinfoomitdate and an empty \pdftrailerid drop the build date and random ID
  if ! latexmk -pdf -interaction=nonstopmode -halt-on-error -silent \
         -usepretex='\pdfinfoomitdate=1\pdftrailerid{}' \
         -auxdir="build/.aux/$dir" -outdir="$dir" "$f" >/dev/null; then
    echo "    FAILED, see build/.aux/$dir/$name.log"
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

# build/site: every render in the repo (not just the ones built now) plus an
# index page, for GitHub Pages.
site="build/site"
rm -rf "$site"; mkdir -p "$site"
mapfile -t all < <(find_figures)
{
  echo '<!DOCTYPE html><html><head><meta charset="utf-8"><title>technical-media</title>'
  echo '<style>body{font-family:sans-serif;max-width:900px;margin:2em auto;padding:0 1em}'
  echo 'figure{margin:2em 0}img{max-width:100%;border:1px solid #eee}</style></head><body>'
  echo '<h1>technical-media</h1>'
  for f in "${all[@]}"; do
    base="${f%.tex}"
    for ext in pdf svg png; do
      if [ -e "$base.$ext" ]; then
        mkdir -p "$site/$(dirname "$f")"; cp "$base.$ext" "$site/$base.$ext"
      fi
    done
    if [ -e "$base.svg" ]; then
      echo "<figure><a href=\"$base.svg\"><img src=\"$base.svg\" alt=\"$base\"></a>"
      echo "<figcaption>$f · <a href=\"$base.pdf\">pdf</a> · <a href=\"$base.png\">png</a></figcaption></figure>"
    elif [ -e "$base.pdf" ]; then
      echo "<p><a href=\"$base.pdf\">$base.pdf</a></p>"
    fi
  done
  echo '</body></html>'
} > "$site/index.html"

if [ "${#failed[@]}" -gt 0 ]; then
  printf 'Failed: %s\n' "${failed[@]}"
  exit 1
fi
echo "Done: ${#files[@]} file(s)"
