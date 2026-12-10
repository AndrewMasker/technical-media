#!/usr/bin/env bash
# Live preview of one animation, like `latexmk -pvc` for a figure: re-renders on
# every save of the animation or of style/, at low quality so it's quick.
#
#   scripts/preview.sh kwm/website/filter_loop.py        # 480p15
#   scripts/preview.sh kwm/website/filter_loop.py m      # 720p30
#
# Output: build/preview/<path>/<name>.mp4 and <name>.png (its last frame).
# Keep the PNG open in a viewer that reloads (VS Code, Okular, Eye of GNOME) to
# see the end state update as you save, and play the MP4 for the motion.
# Ctrl-C to stop.
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "usage: scripts/preview.sh path/to/animation.py [quality: l|m|h|p|k]" >&2
  exit 2
fi
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

# One render; watchfiles below runs this on every save
if [ "$1" = "--once" ]; then
  f="$2"; quality="$3"; out="build/preview/$(dirname "$f")"
  echo "==> $f"
  scripts/render-animation.sh "$f" "$out" "$quality" && echo "    $out/$(basename "$f" .py).mp4"
  exit 0   # a failed render is reported above; keep watching
fi

f="${1#./}"
quality="${2:-l}"
uv sync --locked --quiet
echo "Watching $f and style/ (Ctrl-C to stop)"
exec uv run --no-sync watchfiles --sigint-timeout 1 \
  "scripts/preview.sh --once $f $quality" "$f" style
