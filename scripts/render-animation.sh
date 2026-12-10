#!/usr/bin/env bash
# Render one Manim animation to <outdir>/<name>.mp4 plus <outdir>/<name>.png, a
# poster of its last frame (for README previews and <video poster=...>).
#
#   scripts/render-animation.sh kwm/website/filter_loop.py build/site/kwm/website [quality]
#
# quality is Manim's: l (480p15), m (720p30), h (1080p60, default), p (1440p60), k (4K).
# One animation per file: the file must define exactly one Scene.
# Manim's working files and log go to build/.manim/<path>/.
# Used by scripts/build.sh and scripts/preview.sh; needs the env from `uv sync`.
set -euo pipefail

f="${1#./}"
out="$2"
quality="${3:-h}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

dir="$(dirname "$f")"
name="$(basename "$f" .py)"
media="build/.manim/$dir/$name"
log="$media.log"
mkdir -p "$media" "$out"
# Only this render's videos may be in videos/ (Manim keeps its TeX cache next to it)
rm -rf "$media/videos"

# -a renders every Scene in the file, so a file with two scenes is caught below
# instead of Manim stopping to ask which one to render.
if ! uv run --no-sync manim render -q"$quality" -a --progress_bar none \
       --media_dir "$media" "$f" >"$log" 2>&1; then
  echo "    FAILED, see $log"
  exit 1
fi

mapfile -t videos < <(find "$media/videos" -name '*.mp4' -not -path '*/partial_movie_files/*' 2>/dev/null)
if [ "${#videos[@]}" -ne 1 ]; then
  echo "    FAILED: $f must define exactly one Scene (found ${#videos[@]} videos), see $log"
  exit 1
fi

rm -f "$out/$name.mp4" "$out/$name.png"
uv run --no-sync python scripts/finish-video.py "${videos[0]}" "$out/$name.mp4" "$out/$name.png" >>"$log" 2>&1 \
  || { echo "    FAILED to finish the video, see $log"; exit 1; }
