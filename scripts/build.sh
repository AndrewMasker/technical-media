#!/usr/bin/env bash
# Build figures and animations into build/site/, mirroring the source layout:
#
#   kwm/website/planning_rollout.tex  ->  build/site/kwm/website/planning_rollout.{pdf,svg,png}
#   kwm/website/filter_loop.py        ->  build/site/kwm/website/filter_loop.{mp4,png}
#
#   scripts/build.sh                                  # everything in the repo
#   scripts/build.sh kwm/website/planning_rollout.tex     # just these files
#
# Single-page figures get .pdf, .svg (for the web) and .png (for previews).
# Multi-page documents such as slide decks only get the PDF.
# Animations (Manim) get .mp4 and a .png poster of their last frame; set
# MANIM_QUALITY (l, m, h, p, k) to render them at other than 1080p60.
# build/site/index.html shows every figure built so far; open it in a browser.
# build/site/README.md shows the same on GitHub, on the `build` branch CI pushes.
# LaTeX's working files go to build/.aux/.
#
# Renders are build output: they are never committed to master, so they can't go
# stale there. CI pushes build/site/ to the `build` branch and to GitHub Pages.
# Builds are reproducible (no dates or random IDs in the PDF), so rebuilding an
# unchanged figure gives identical files.
#
# A figure is any .tex file outside style/ and build/ that contains \documentclass.
# An animation is any .py file outside style/, scripts/ and build/ that imports manim.
# Needs: latexmk, pdflatex, and poppler-utils (pdftocairo, pdfinfo); for animations
# also uv (it installs Manim from uv.lock) and Manim's system libraries (README).
# Set BUILD_LABEL to show where a build came from on the index pages (CI sets it).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
export TEXINPUTS="$root/style//:${TEXINPUTS:-}"   # trailing colon keeps TeX's defaults
site="build/site"

# media/ is where Manim puts its files when run by hand without --media_dir
skip=(-not -path './style/*' -not -path './build/*' -not -path './.git/*' -not -path './.venv/*' -not -path './media/*')
find_figures() {
  find . -name '*.tex' "${skip[@]}" -print0 \
    | xargs -0 -r grep -l '\\documentclass' | sed 's|^\./||' | sort
}
find_animations() {
  find . -name '*.py' "${skip[@]}" -not -path './scripts/*' -print0 \
    | xargs -0 -r grep -lE '^(from manim import|import manim)' | sed 's|^\./||' | sort
}
find_all() { { find_figures; find_animations; } | sort; }

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  mapfile -t files < <(find_all)
  rm -rf "$site"   # a full build starts clean, so deleted figures disappear
fi

if [ "${#files[@]}" -eq 0 ]; then
  echo "No figures found."; exit 0
fi

build_figure() {
  local f="$1" dir name out pdf pages
  dir="$(dirname "$f")"
  name="$(basename "$f" .tex)"
  out="$site/$dir"
  # \pdfinfoomitdate and an empty \pdftrailerid drop the build date and random ID
  if ! latexmk -pdf -interaction=nonstopmode -halt-on-error -silent \
         -usepretex='\pdfinfoomitdate=1\pdftrailerid{}' \
         -auxdir="build/.aux/$dir" -outdir="$out" "$f" >/dev/null; then
    echo "    FAILED, see build/.aux/$dir/$name.log"
    return 1
  fi
  pdf="$out/$name.pdf"
  rm -f "$out/$name.svg" "$out/$name.png"
  pages="$(pdfinfo "$pdf" | awk '/^Pages:/ {print $2}')"
  if [ "$pages" = "1" ]; then
    pdftocairo -svg "$pdf" "$out/$name.svg"
    pdftocairo -png -r 200 -singlefile "$pdf" "$out/$name"
  fi
}

# Manim comes from uv.lock, so every machine renders with the same versions.
# Synced once, and only when there is an animation to build.
manim_ready=""
build_animation() {
  local f="$1"
  if [ -z "$manim_ready" ]; then
    if ! command -v uv >/dev/null; then
      echo "    FAILED: animations need uv, see README.md"; return 1
    fi
    # a failed sync is usually missing cairo/pango headers (README.md, Building)
    uv sync --locked --quiet || { echo "    FAILED: uv sync, see the error above"; return 1; }
    manim_ready=1
  fi
  scripts/render-animation.sh "$f" "$site/$(dirname "$f")" "${MANIM_QUALITY:-h}"
}

failed=()
for f in "${files[@]}"; do
  f="${f#./}"
  echo "==> $f"
  case "$f" in
    *.tex) build_figure "$f"    || failed+=("$f") ;;
    *.py)  build_animation "$f" || failed+=("$f") ;;
    *)     echo "    FAILED: not a .tex figure or .py animation"; failed+=("$f") ;;
  esac
done

# Index pages of everything in the repo that has been built: index.html for a
# browser and Pages, README.md for GitHub's view of the `build` branch.
mapfile -t all < <(find_all)
mkdir -p "$site"
{
  echo '<!DOCTYPE html><html><head><meta charset="utf-8"><title>technical-media</title>'
  echo '<style>body{font-family:sans-serif;max-width:900px;margin:2em auto;padding:0 1em}'
  echo 'figure{margin:2em 0}img,video{max-width:100%;border:1px solid #eee}.meta{color:#888}.fail{color:#c00}</style></head><body>'
  echo '<h1>technical-media</h1>'
  if [ -n "${BUILD_LABEL:-}" ]; then echo "<p class=\"meta\">${BUILD_LABEL}</p>"; fi
  for f in "${failed[@]}"; do echo "<p class=\"fail\">Failed to build: $f</p>"; done
  for f in "${all[@]}"; do
    base="${f%.*}"
    if [ -e "$site/$base.mp4" ]; then
      echo "<figure><video src=\"$base.mp4\" poster=\"$base.png\" controls loop muted playsinline></video>"
      echo "<figcaption>$f · <a href=\"$base.mp4\">mp4</a> · <a href=\"$base.png\">png</a></figcaption></figure>"
    elif [ -e "$site/$base.svg" ]; then
      echo "<figure><a href=\"$base.svg\"><img src=\"$base.svg\" alt=\"$base\"></a>"
      echo "<figcaption>$f · <a href=\"$base.pdf\">pdf</a> · <a href=\"$base.png\">png</a></figcaption></figure>"
    elif [ -e "$site/$base.pdf" ]; then
      echo "<p><a href=\"$base.pdf\">$base.pdf</a></p>"
    fi
  done
  echo '</body></html>'
} > "$site/index.html"
{
  echo '# technical-media renders'
  echo
  echo 'Build output only. Edit the sources (`.tex`, `.py`) on `master`; this branch is rebuilt by CI.'
  echo
  if [ -n "${BUILD_LABEL:-}" ]; then echo "${BUILD_LABEL}"; echo; fi
  for f in "${failed[@]}"; do echo "**Failed to build:** \`$f\`"; echo; done
  for f in "${all[@]}"; do
    base="${f%.*}"
    if [ -e "$site/$base.mp4" ]; then
      # GitHub won't play a video from a README, so show the poster, linked to it
      echo "### \`$base\`"
      echo
      echo "[mp4]($base.mp4) · [png]($base.png) · animation, click to play"
      echo
      echo "[![$base]($base.png)]($base.mp4)"
      echo
    elif [ -e "$site/$base.png" ]; then
      echo "### \`$base\`"
      echo
      echo "[pdf]($base.pdf) · [svg]($base.svg) · [png]($base.png)"
      echo
      echo "![$base]($base.png)"
      echo
    elif [ -e "$site/$base.pdf" ]; then
      echo "### [\`$base.pdf\`]($base.pdf)"
      echo
    fi
  done
} > "$site/README.md"

if [ "${#failed[@]}" -gt 0 ]; then
  printf 'Failed: %s\n' "${failed[@]}"
  exit 1
fi
echo "Done: ${#files[@]} file(s). Open $site/index.html to see them."
