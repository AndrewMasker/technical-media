# technical-media
A place with my technical media, like figures and some presentations.

Figures are written in [TikZ](https://tikz.dev/) and share one style, so everything
across projects looks like it belongs together.

**Renders of `master`:** [browse the `build` branch](https://github.com/AndrewMasker/technical-media/tree/build)
· [index on the website](https://andrewmasker.com/technical-media/)

Like the CV repo, only sources live on `master`. CI builds every figure (PDF, SVG,
PNG) on each push and publishes the renders to the `build` branch and to GitHub
Pages, so they always match the latest sources.

## Layout

```
style/
  technical-media.sty   shared look: palette, node and arrow styles, sizes
  kwm.sty               K-WM notation (\K, \Khat, \Pm, ...); one .sty per project as needed
<project>/
  <use>/                where the media is for, e.g. website/, talk/, paper/
    <figure>.tex        one figure per file, \documentclass[tikz]{standalone}
scripts/build.sh        builds figures into build/site/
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

The renders go to `build/site/`, mirroring the sources: `kwm/website/planning_rollout.tex`
gives `build/site/kwm/website/planning_rollout.{pdf,svg,png}`, and
`build/site/index.html` shows them all. Multi-page documents (slides) only get a PDF.
Everything in `build/` is gitignored; you never commit renders.

Builds are reproducible: the PDF has no build date or random ID, so rebuilding an
unchanged figure produces identical files.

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

## Builds

Same as the CV repo:

- **Push to `master`:** CI builds every figure and force-pushes the renders to the
  [`build` branch](https://github.com/AndrewMasker/technical-media/tree/build), whose
  README shows them all, and publishes them to GitHub Pages for the website.
- **Pull request:** CI builds the PR and force-pushes its renders to
  `build-pr-<number>` (linked from the run's summary). That branch is deleted when
  the PR closes. Renders are also attached to every run as the `figures` artifact.

The `build` branches hold one commit with nothing but renders, replaced on every
build, so they never show renders from an older commit. If a figure fails to build,
the failure is listed at the top of the branch's README, and Pages keeps the last
good version so the website never loses a figure.
