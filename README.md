# technical-media
A place with my technical media, like figures and some presentations.

Figures are written in [TikZ](https://tikz.dev/) and share one style, so everything
across projects looks like it belongs together. CI builds every figure to PDF, SVG and
PNG and publishes them with GitHub Pages.

## Layout

```
style/
  technical-media.sty   shared look: palette, node and arrow styles, sizes
  kwm.sty               K-WM notation (\K, \Khat, \Pm, ...); one .sty per project as needed
<project>/
  <use>/                where the media is for, e.g. website/, talk/, paper/
    <figure>.tex        one figure per file, \documentclass[tikz]{standalone}
scripts/build.sh        builds everything into build/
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
scripts/build.sh kwm/website/predict_step.tex   # one figure
```

Output mirrors the source layout: `build/kwm/website/predict_step.{pdf,svg,png}`.
Multi-page documents (slides) only get a PDF.

### Live preview while editing

From the repo root:

```bash
latexmk -pvc kwm/website/predict_step.tex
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

After a merge to `master`, CI publishes `build/` to GitHub Pages:

```
https://andrewmasker.com/technical-media/kwm/website/predict_step.svg
```

`https://andrewmasker.com/technical-media/` shows an index of every figure.
Pages has to be enabled once: **Settings → Pages → Source: GitHub Actions**.

On a pull request, CI builds everything and posts a comment on the PR with an image
of each changed figure (every figure, if the shared style or the build changed). The
comment is edited on each push, so it always shows the latest render. The images live
on the `previews` branch, which only CI writes to and which is safe to delete. The
full output (PDF, SVG, PNG) is also attached as the `figures` artifact on the run.
