# technical-media
A place with my technical media, like figures and some presentations.

Figures are written in [TikZ](https://tikz.dev/) and share one style, so everything
across projects looks like it belongs together. Only the sources are committed: the
renders (PDF, SVG, PNG) are built from them, by you locally into `build/` and by CI for
GitHub Pages and pull requests, so there are never stale renders in the repo.

## Layout

```
style/
  technical-media.sty   shared look: palette, node and arrow styles, sizes
  kwm.sty               K-WM notation (\K, \Khat, \Pm, ...); one .sty per project as needed
<project>/
  <use>/                where the media is for, e.g. website/, talk/, paper/
    <figure>.tex        one figure per file, \documentclass[tikz]{standalone}
scripts/build.sh        builds figures into build/site/ (gitignored)
scripts/pr-preview.sh   CI: before/after images on pull requests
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

The renders go to `build/site/`, mirroring the source: `kwm/website/planning_rollout.tex`
gives `build/site/kwm/website/planning_rollout.{pdf,svg,png}`. Multi-page documents
(slides) only get a PDF. Open `build/site/index.html` in a browser to see every figure
you have built. `build/` is gitignored, so renders are never committed.

Builds are reproducible: the PDF has no build date or random ID, so rebuilding an
unchanged figure produces identical files. CI relies on this to tell which figures a
pull request changed.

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

Every push to `master` (a direct push or a merged PR) makes CI build every figure from
source and publish it to GitHub Pages:

```
https://andrewmasker.com/technical-media/kwm/website/planning_rollout.svg
```

`https://andrewmasker.com/technical-media/` shows an index of every figure, with the
commit it was built from. Pages has to be enabled once: **Settings → Pages → Source:
GitHub Actions**. If a figure fails to build, the run fails and the site keeps the
last good build; the index's commit shows which one that is.

## What CI does

- **Push to `master`:** builds everything and deploys it to Pages. It never commits.
- **Pull request from a branch in this repo:** builds the PR and the branch it targets,
  and posts one comment on the PR with **before / after** images of every figure that
  changed (plus new and removed ones). Each push rebuilds and updates the same comment;
  if the build fails, the comment says so instead of showing older images. The images
  are stored on the `previews` branch under `pr-<number>/<commit>/`. That branch is
  written only by CI, isn't part of the source, and is safe to delete.
- **Every run:** the `figures` artifact on the run page holds all renders (PDF/SVG/PNG).

PRs from forks get only the artifact, since their token can't write to this repo.
