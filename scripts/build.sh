#!/usr/bin/env bash
# Build figures into build/site/, mirroring the source layout:
#
#   kwm/website/planning_rollout.tex  ->  build/site/kwm/website/planning_rollout.{pdf,svg,png}
#
#   scripts/build.sh                                  # every figure in the repo
#   scripts/build.sh kwm/website/planning_rollout.tex     # just these files
#
# Single-page figures get .pdf, .svg (for the web) and .png (for previews).
# Multi-page documents such as slide decks only get the PDF.
# build/site/index.html shows every figure built so far; open it in a browser.
# CI publishes build/site/ to GitHub Pages. LaTeX's working files go to build/.aux/.
#
# Renders are build output: they are never committed, so they can't go stale.
# Builds are reproducible (no dates or random IDs in the PDF), so rebuilding an
# unchanged figure gives identical files.
#
# A figure is any .tex file outside style/ and build/ that contains \documentclass.
# Needs: latexmk, pdflatex, and poppler-utils (pdftocairo, pdfinfo).
# Set BUILD_LABEL to show where a build came from on the index page (CI sets it).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export TEXINPUTS="$root/style//:${TEXINPUTS:-}"   # trailing colon keeps TeX's defaults
site="build/site"

find_figures() {
  find . -name '*.tex' -not -path './style/*' -not -path './build/*' -not -path './.git/*' -print0 \
    | xargs -0 -r grep -l '\\documentclass' | sed 's|^\./||' | sort
}

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  mapfile -t files < <(find_figures)
  rm -rf "$site"   # a full build starts clean, so deleted figures disappear
fi

if [ "${#files[@]}" -eq 0 ]; then
  echo "No figures found."; exit 0
fi

failed=()
for f in "${files[@]}"; do
  f="${f#./}"
  dir="$(dirname "$f")"
  name="$(basename "$f" .tex)"
  out="$site/$dir"
  echo "==> $f"
  # \pdfinfoomitdate and an empty \pdftrailerid drop the build date and random ID
  if ! latexmk -pdf -interaction=nonstopmode -halt-on-error -silent \
         -usepretex='\pdfinfoomitdate=1\pdftrailerid{}' \
         -auxdir="build/.aux/$dir" -outdir="$out" "$f" >/dev/null; then
    echo "    FAILED, see build/.aux/$dir/$name.log"
    failed+=("$f")
    continue
  fi
  pdf="$out/$name.pdf"
  rm -f "$out/$name.svg" "$out/$name.png"
  pages="$(pdfinfo "$pdf" | awk '/^Pages:/ {print $2}')"
  if [ "$pages" = "1" ]; then
    pdftocairo -svg "$pdf" "$out/$name.svg"
    pdftocairo -png -r 200 -singlefile "$pdf" "$out/$name"
  fi
done

# Index page of every figure in the repo that has been built.
mapfile -t all < <(find_figures)
{
  echo '<!DOCTYPE html><html><head><meta charset="utf-8"><title>technical-media</title>'
  echo '<style>body{font-family:sans-serif;max-width:900px;margin:2em auto;padding:0 1em}'
  echo 'figure{margin:2em 0}img{max-width:100%;border:1px solid #eee}.meta{color:#888}</style></head><body>'
  echo '<h1>technical-media</h1>'
  if [ -n "${BUILD_LABEL:-}" ]; then echo "<p class=\"meta\">${BUILD_LABEL}</p>"; fi
  for f in "${all[@]}"; do
    base="${f%.tex}"
    if [ -e "$site/$base.svg" ]; then
      echo "<figure><a href=\"$base.svg\"><img src=\"$base.svg\" alt=\"$base\"></a>"
      echo "<figcaption>$f · <a href=\"$base.pdf\">pdf</a> · <a href=\"$base.png\">png</a></figcaption></figure>"
    elif [ -e "$site/$base.pdf" ]; then
      echo "<p><a href=\"$base.pdf\">$base.pdf</a></p>"
    fi
  done
  echo '</body></html>'
} > "$site/index.html"

if [ "${#failed[@]}" -gt 0 ]; then
  printf 'Failed: %s\n' "${failed[@]}"
  exit 1
fi
echo "Done: ${#files[@]} file(s). Open $site/index.html to see them."
