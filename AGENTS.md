# AGENTS.md

Instructions for AI agents (Claude, Codex, etc.) working in this repo.

## What this repo is

Andrew's technical media: TikZ figures (and later presentations) for his projects,
built to PDF/SVG/PNG next to each source file and served on GitHub Pages for his website
(https://andrewmasker.com/technical-media/...). See README.md for the layout.

## How to work here

- **Never push to `master`.** Make a new branch (`bot/<short-description>`), commit,
  push and open a pull request. Andrew reviews and merges.
- **Keep work attributable.** Commit as the agent (the bot account's identity), never
  as Andrew, and end commit messages and PR descriptions with the agent's attribution
  lines.
- **Andrew makes the design calls.** He decides what a figure shows and how it is laid
  out. Don't create new figures, or restructure an existing one, unless asked. When a
  request is ambiguous (which variables, which arrows, emphasis), ask or propose
  options instead of guessing. Mechanical fixes (alignment, consistent styles, build
  breakage) are fine to just do.
- **Renders live next to their `.tex`** (`<name>.pdf/.svg/.png`) and are committed.
  CI rebuilds them and commits any that changed to PR branches (never to `master`,
  which is protected), so you may commit them or leave that to CI. Builds are reproducible, so identical
  renders never create a commit. CI may push a "Render figures" commit to your PR
  branch: pull before pushing more. Never edit a render by hand. `build/` holds only
  LaTeX working files and is gitignored.
- **Never write `[skip ci]` (or `[ci skip]`) in your own commit messages**, even when
  describing CI. GitHub then skips the run for that push, so nothing gets built or
  checked. Only CI's own "Render figures" commits carry it.

## Conventions

- One figure per `.tex` file at `<project>/<use>/<name>.tex` (`use` = `website`,
  `talk`, `paper`, ...), using `\documentclass[tikz,border=4pt]{standalone}`.
- Load styles by package name, never by relative path: `\usepackage{kwm}` for K-WM
  figures, `\usepackage{technical-media}` otherwise. The build puts `style/` on
  `TEXINPUTS`.
- **Use the semantic styles** from `style/technical-media.sty` (`tm/state`,
  `tm/action`, `tm/obs`, `tm/model`, `tm/loss`, `tm/other`, `tm/flow`, `tm/line`,
  `tm/aux`, `tm/note`). Choose by what the thing is, not by color. Don't hard-code
  colors, line widths, arrowheads or label heights in a figure; if a figure needs
  something new, add a style to the shared package so other figures can use it.
- **Use the notation macros** (`\K`, `\Khat`, `\Pm`, `\Cm`, `\Ob`, `\act`, ...) from
  the project's `.sty`. K-WM notation must match the K-WM repo's
  `docs/method_overview.md` (bold capitals for token sets, hat for P's prediction,
  calligraphic for models). Add new symbols to `style/kwm.sty`, not inline.
- Place nodes relative to each other (`left=of P`, `below=of K`) with the default
  `node distance`, not absolute coordinates, so spacing stays consistent.
- **Round every junction.** Wherever a line turns a corner, splits or merges, it
  bends with a rounded corner; never draw a sharp T-junction or a junction dot.
  `tm/line` and `tm/flow` already round corners within one path, so:
  - *Split:* draw each branch as its own path from the shared source, running along
    the shared part and turning off it, e.g. `(A) -| (bend) -| (B)` and
    `(A) -| (bend) -| (C)`.
  - *Merge into one input:* end each branch with `tm/line` at a join point just past
    its bend, then continue with a single `tm/flow`, so only one arrowhead enters
    (see `kwm/website/filter_loop.tex` and `correct_step.tex`).
- New project: add `<project>/` and, if it has notation of its own,
  `style/<project>.sty` that `\RequirePackage{technical-media}`. Add it to the project
  list in README.md.

## Build and check

```bash
scripts/build.sh                      # everything
scripts/build.sh path/to/figure.tex   # one figure
```

Needs `latexmk`, pdflatex (`texlive-latex-extra`, `texlive-pictures`) and
`poppler-utils`. A failed figure prints the path of its log under `build/.aux/`.

**Look at the rendered PNG** (`<path>/<name>.png`) of every figure you touch
before opening a PR: check alignment, overlaps, clipped labels and arrowheads. A
figure that compiles is not necessarily right. In the PR description, say which
figures changed and what to look at.
