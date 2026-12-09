#!/usr/bin/env bash
# CI helper: show a pull request's figure changes in a comment on the PR.
#
#   scripts/pr-preview.sh BEFORE_SITE AFTER_SITE   # build/site of the base and of the PR
#   scripts/pr-preview.sh --failed                  # the PR's build failed
#
# Compares the two builds figure by figure, pushes the before/after PNGs of every
# figure that changed to the `previews` branch (under pr-<number>/<commit>/, replacing
# that PR's older previews), and creates or updates one comment on the PR that shows
# them. With --failed it updates the comment to say the build failed, so the PR never
# shows images from an older commit as if they were current.
#
# Needs: GITHUB_REPOSITORY, PR_NUMBER, HEAD_SHA, RUN_URL and GH_TOKEN (contents and
# pull-requests write). Run from the repo's checkout (its git credentials are used to
# push). DRY_RUN=1 only prints what it would do.
set -euo pipefail

marker='<!-- figure-preview -->'
sha="${HEAD_SHA:0:7}"
repo="$GITHUB_REPOSITORY"
body="$(mktemp)"

post_comment() {
  if [ -n "${DRY_RUN:-}" ]; then echo "--- comment ---"; cat "$body"; return; fi
  id="$(gh api "repos/$repo/issues/$PR_NUMBER/comments" --paginate \
          --jq ".[] | select(.body | contains(\"$marker\")) | .id" | head -n1)"
  if [ -n "$id" ]; then
    gh api -X PATCH "repos/$repo/issues/comments/$id" -F body=@"$body" >/dev/null
  else
    gh api "repos/$repo/issues/$PR_NUMBER/comments" -F body=@"$body" >/dev/null
  fi
}

if [ "${1:-}" = "--failed" ]; then
  {
    echo "$marker"
    echo "### Figures: build failed at $sha"
    echo
    echo "No previews for this commit. See the [run log]($RUN_URL)."
  } > "$body"
  post_comment
  exit 0
fi

mkdir -p "$1" "$2"
before="$(cd "$1" && pwd)"; after="$(cd "$2" && pwd)"

# Every figure in either build, by path without extension.
mapfile -t figs < <( (cd "$before" && find . -name '*.pdf'; cd "$after" && find . -name '*.pdf') \
                     | sed 's|^\./||; s|\.pdf$||' | sort -u)

changed=(); added=(); removed=()
for f in "${figs[@]}"; do
  if [ ! -e "$before/$f.pdf" ]; then added+=("$f")
  elif [ ! -e "$after/$f.pdf" ]; then removed+=("$f")
  elif ! cmp -s "$before/$f.pdf" "$after/$f.pdf"; then changed+=("$f")
  fi
done

# Publish the images to the previews branch.
dir="pr-$PR_NUMBER/$sha"
img() { echo "https://github.com/$repo/blob/previews/$dir/$1/$2.png?raw=true"; }
if [ $(( ${#changed[@]} + ${#added[@]} + ${#removed[@]} )) -gt 0 ] && [ -z "${DRY_RUN:-}" ]; then
  wt="$(mktemp -d)/previews"
  if git fetch -q --depth=1 origin previews 2>/dev/null; then
    git worktree add -q --detach "$wt" FETCH_HEAD
  else
    git worktree add -q --detach "$wt"
    git -C "$wt" switch -q --orphan "previews-$$"
    printf '# previews\n\nFigure previews for pull requests, written by CI (scripts/pr-preview.sh).\nNot part of the source; safe to delete.\n' > "$wt/README.md"
  fi
  rm -rf "$wt/pr-$PR_NUMBER"
  for f in "${changed[@]}" "${removed[@]}"; do
    if [ -e "$before/$f.png" ]; then mkdir -p "$wt/$dir/before/$(dirname "$f")"; cp "$before/$f.png" "$wt/$dir/before/$f.png"; fi
  done
  for f in "${changed[@]}" "${added[@]}"; do
    if [ -e "$after/$f.png" ]; then mkdir -p "$wt/$dir/after/$(dirname "$f")"; cp "$after/$f.png" "$wt/$dir/after/$f.png"; fi
  done
  git -C "$wt" add -A
  git -C "$wt" -c user.name="github-actions[bot]" \
      -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
      commit -q -m "Previews for #$PR_NUMBER at $sha"
  # Another PR may have pushed in the meantime: replay this one commit on top.
  for try in 1 2 3; do
    git -C "$wt" push -q origin HEAD:refs/heads/previews && break
    [ "$try" = 3 ] && exit 1
    git -C "$wt" fetch -q --depth=1 origin previews
    git -C "$wt" rebase -q --onto FETCH_HEAD HEAD~1
  done
  git worktree remove --force "$wt"
  git branch -q -D "previews-$$" 2>/dev/null || true
fi

# The comment.
cell() { # side, figure
  if [ -e "$([ "$1" = before ] && echo "$before" || echo "$after")/$2.png" ]; then
    echo "<img src=\"$(img "$1" "$2")\" width=\"420\">"
  else
    echo "(PDF only: multi-page)"
  fi
}
{
  echo "$marker"
  echo "### Figures at $sha"
  echo
  if [ $(( ${#changed[@]} + ${#added[@]} + ${#removed[@]} )) -eq 0 ]; then
    echo "No figure changed."
  fi
  for f in "${changed[@]}"; do
    echo "**Changed:** \`$f\`"; echo
    echo "| Before | After |"; echo "| --- | --- |"
    echo "| $(cell before "$f") | $(cell after "$f") |"; echo
  done
  for f in "${added[@]}"; do
    echo "**New:** \`$f\`"; echo; echo "$(cell after "$f")"; echo
  done
  for f in "${removed[@]}"; do
    echo "**Removed:** \`$f\`"; echo; echo "$(cell before "$f")"; echo
  done
  echo "<sub>Rebuilt from source on every push; this comment always shows the latest"
  echo "commit. All renders (PDF/SVG/PNG): the \`figures\` artifact of [this run]($RUN_URL).</sub>"
} > "$body"
post_comment
