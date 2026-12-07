#!/usr/bin/env bash
# CI helper: show a pull request's rendered figures on the PR itself.
#
# Copies the PNG renders from build/ to the `previews` branch (pr-<N>/<sha>/...),
# then posts one comment on the PR with the images, and edits that same comment
# on later pushes. The same text goes on the workflow run's summary page.
#
# Shows only the figures whose .tex changed, or every figure if anything that
# affects all of them changed (style/, scripts/ or the workflow).
#
# Env (set by the workflow): GITHUB_REPOSITORY, PR_NUMBER, BASE_SHA, HEAD_SHA,
# GH_TOKEN. Set DRY_RUN=1 to print the comment instead of pushing and posting.
set -euo pipefail

: "${GITHUB_REPOSITORY:?}" "${PR_NUMBER:?}" "${BASE_SHA:?}" "${HEAD_SHA:?}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

marker='<!-- figure-previews -->'
short="${HEAD_SHA:0:7}"
dest="pr-$PR_NUMBER/$short"
raw="https://raw.githubusercontent.com/$GITHUB_REPOSITORY/previews/$dest"

# --- which figures to show -------------------------------------------------
changed="$(git diff --name-only "$BASE_SHA...$HEAD_SHA")"
mapfile -t pngs < <(cd build && find . -name '*.png' -not -path './preview/*' | sed 's|^\./||' | sort)

if grep -qE '^(style/|scripts/|\.github/workflows/)' <<<"$changed"; then
  scope="Shared style or build changed, so every figure is shown."
  show=("${pngs[@]}")
else
  scope="Figures changed in this PR."
  show=()
  for p in "${pngs[@]}"; do
    if grep -qxF "${p%.png}.tex" <<<"$changed"; then show+=("$p"); fi
  done
fi

# --- comment text ----------------------------------------------------------
body="$(mktemp)"
{
  echo "$marker"
  echo "### Figure previews"
  echo
  if [ "${#show[@]}" -eq 0 ]; then
    echo "No figures changed in this PR (as of \`$short\`)."
  else
    echo "Rendered at \`$short\`. $scope"
    for p in "${show[@]}"; do
      echo
      echo "**\`${p%.png}.tex\`**"
      echo
      echo "<img src=\"$raw/$p\" alt=\"${p%.png}\">"
    done
  fi
  echo
  echo "<sub>Multi-page documents (slides) have no preview; download the \`figures\` artifact from the workflow run.</sub>"
} > "$body"

if [ "${DRY_RUN:-0}" = "1" ]; then
  cat "$body"; exit 0
fi

# --- publish PNGs to the previews branch -----------------------------------
if [ "${#show[@]}" -gt 0 ]; then
  wt="$(mktemp -d)"
  trap 'git worktree remove --force "$wt" 2>/dev/null || true' EXIT
  git config user.name  "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  if git ls-remote --exit-code --heads origin previews >/dev/null; then
    git fetch --depth 1 origin previews
    git worktree add -B previews "$wt" FETCH_HEAD
  else
    git worktree add --orphan -b previews "$wt"
    printf '# previews\n\nPNG renders for pull request comments, written by CI. Safe to delete.\n' > "$wt/README.md"
  fi
  rm -rf "$wt/pr-$PR_NUMBER"          # keep only the latest push of each PR
  for p in "${show[@]}"; do
    mkdir -p "$wt/$dest/$(dirname "$p")"
    cp "build/$p" "$wt/$dest/$p"
  done
  git -C "$wt" add -A
  git -C "$wt" commit -q -m "Previews for PR #$PR_NUMBER at $short"
  for attempt in 1 2 3; do             # another PR may have pushed meanwhile
    git -C "$wt" push origin previews && break
    [ "$attempt" = 3 ] && exit 1
    git -C "$wt" pull --rebase origin previews
  done
fi

# --- post or update the PR comment, and the run summary ---------------------
existing="$(gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" --paginate \
             --jq ".[] | select(.body | startswith(\"$marker\")) | .id" | head -n1 || true)"
if [ -n "$existing" ]; then
  gh api -X PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$existing" -F body=@"$body" >/dev/null
else
  gh api "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -F body=@"$body" >/dev/null
fi
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then tail -n +2 "$body" >> "$GITHUB_STEP_SUMMARY"; fi
echo "Posted previews for ${#show[@]} figure(s)."
