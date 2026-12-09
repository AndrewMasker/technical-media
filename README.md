# technical-media
A place with my technical media, like figures and some presentations.

Figures are written in [TikZ](https://tikz.dev/) and share one style, so everything
across projects looks like it belongs together. Each figure's renders (PDF, SVG, PNG)
sit right next to its `.tex`, and CI keeps them up to date and publishes them with
GitHub Pages.

## Layout

```
style/
  technical-media.sty   shared look: palette, node and arrow styles, sizes
  kwm.sty               K-WM notation (\K, \Khat, \Pm, ...); one .sty per project as needed
<project>/
  <use>/                where the media is for, e.g. website/, talk/, paper/
    <figure>.tex        one figure per file, \documentclass[tikz]{standalone}
    <figure>.pdf/.svg/.png   its renders, kept up to date by CI
scripts/build.sh        builds figures (renders next to the .tex)
latexmkrc               live preview for one figure
```

Current projects:

- `kwm/`: Knowledge-State World Model ([K-WM repo](https://github.com/AndrewMasker/K-WM))

## Building

Needs a TeX distribution with `latexmk` and poppler (`pdftocairo`, `pdfinfo`).
On Debian/Ubuntu:

```bash
sudo apt install latexmk texlive-latex-extra texlive-pictures poppler-utils
```

```bash
scripts/build.sh                                # every figure
scripts/build.sh kwm/website/planning_rollout.tex   # one figure
```

The renders are written next to the source: `kwm/website/planning_rollout.tex` gives
`kwm/website/planning_rollout.{pdf,svg,png}`. Multi-page documents (slides) only get a PDF.
LaTeX's working files go to `build/` (gitignored).

Builds are reproducible: the PDF has no build date or random ID, so rebuilding an
unchanged figure produces identical files and git shows no change.

### Live preview while editing

From the repo root:

```bash
latexmk -pvc kwm/website/planning_rollout.tex
```

This recompiles on every save into `build/preview/`. Open the PDF there in a viewer
that reloads automatically (Okular, Evince, VS Code). In VS Code with LaTeX Workshop,
set `latex-workshop.latex.recipe.default` to use latexmk so it picks up `latexmkrc`.

## Writing a figure

```latex
\documentclass[tikz,border=4pt]{standalone}
\usepackage{kwm}            % or \usepackage{technical-media} outside K-WM

\begin{document}
\begin{tikzpicture}
  \node[tm/model]                 (P) {$\Pm$};
  \node[tm/state, left=of P]      (K) {$\K_t$};
  \draw[tm/flow] (K) -- (P);
\end{tikzpicture}
\end{document}
```

Styles, by what a thing is (not by its color):

| Style | Use for |
| --- | --- |
| `tm/state` | beliefs, latent states |
| `tm/action` | actions, controls |
| `tm/obs` | observations, sensor data |
| `tm/model` | learned models, networks |
| `tm/loss` | losses, objectives |
| `tm/other` | anything else |
| `tm/flow` | main arrow |
| `tm/line` | line with no arrowhead (e.g. merging into another arrow) |
| `tm/aux` | dashed arrow for training-only or feedback paths |
| `tm/note` | small text annotations |

Every node style shares a fixed label height and depth, so hats and subscripts never
change a node's size and baselines line up. Colors, line widths, arrowheads and spacing
are set once in `style/technical-media.sty`.

## Using figures on the website

After a merge to `master`, CI publishes every render to GitHub Pages:

```
https://andrewmasker.com/technical-media/kwm/website/planning_rollout.svg
```

`https://andrewmasker.com/technical-media/` shows an index of every figure.
Pages has to be enabled once: **Settings → Pages → Source: GitHub Actions**.

## What CI does

On every pull request from a branch in this repo, CI builds all figures and commits
any renders that changed to the PR's branch ("Render figures [skip ci]", by
`github-actions[bot]`), so the new images show up in the PR's **Files changed** tab,
where GitHub shows image diffs (side by side, swipe, onion skin). They reach `master`
when the PR merges.

On a push to `master`, CI builds everything and publishes it to Pages, but never
commits: `master` is protected. Pages is deployed from the build itself, not from a
branch, so it is always current. If a committed render is out of date, the run shows
a warning; open a PR to commit the fresh one.

You don't have to build or commit renders yourself, but you can; identical renders
make no new commit. Because CI may add a commit to your PR branch, run `git pull`
before pushing more changes to it.
