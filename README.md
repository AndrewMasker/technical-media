# technical-media
A place with my technical media, like figures, animations and some presentations.

Figures are written in [TikZ](https://tikz.dev/) and animations in
[Manim](https://www.manim.community/). Both share one style, so everything across
projects looks like it belongs together.

**Renders of `master`:** [browse the `build` branch](https://github.com/AndrewMasker/technical-media/tree/build)
· [index on the website](https://andrewmasker.com/technical-media/)

Like the CV repo, only sources live on `master`. CI builds every figure (PDF, SVG,
PNG) and animation (MP4, PNG poster) on each push and publishes the renders to the `build` branch and to GitHub
Pages, so they always match the latest sources.

## Layout

```
style/
  technical-media.sty   shared look: palette, node and arrow styles, sizes
  kwm.sty               K-WM notation (\K, \Khat, \Pm, ...); one .sty per project as needed
  technical_media/      the same look for Manim (Python): import technical_media as tm
<project>/
  <use>/                where the media is for, e.g. website/, talk/, paper/
    <figure>.tex        one figure per file, \documentclass[tikz]{standalone}
    <animation>.py      one animation per file: one Manim Scene
scripts/build.sh        builds figures and animations into build/site/
scripts/preview.sh      live preview for one animation
latexmkrc               live preview for one figure
pyproject.toml, uv.lock Manim and its Python packages, pinned (uv)
```

Current projects:

- `kwm/`: Knowledge-State World Model ([K-WM repo](https://github.com/AndrewMasker/K-WM))
- `examples/`: a short demo animation that checks the Manim setup (delete once real
  animations exist)

## Building

Needs a TeX distribution with `latexmk` and poppler (`pdftocairo`, `pdfinfo`).
Animations also need [uv](https://docs.astral.sh/uv/), `dvisvgm` (Manim turns TeX
into shapes with it) and cairo's and pango's headers (on Linux, uv builds pycairo
and manimpango from source). On Debian/Ubuntu:

```bash
sudo apt install latexmk texlive-latex-extra texlive-pictures poppler-utils \
                 dvisvgm libcairo2-dev libpango1.0-dev pkg-config
curl -LsSf https://astral.sh/uv/install.sh | sh     # uv, once
```

On macOS: MacTeX (has `dvisvgm`), then `brew install poppler cairo pkg-config uv` (Manim's
Python packages come prebuilt on macOS).

uv handles all of Python: `scripts/build.sh` runs `uv sync --locked`, which installs
the Python in `.python-version` and the exact Manim in `uv.lock` into `.venv/`,
locally and in CI alike. You never activate the venv; `uv run` uses it.

```bash
scripts/build.sh                                # every figure
scripts/build.sh kwm/website/planning_rollout.tex   # one figure
```

The renders go to `build/site/`, mirroring the sources: `kwm/website/planning_rollout.tex`
gives `build/site/kwm/website/planning_rollout.{pdf,svg,png}`, and
`build/site/index.html` shows them all. Multi-page documents (slides) only get a PDF.
An animation `kwm/website/filter_loop.py` gives `filter_loop.mp4` (1080p60, H.264)
and `filter_loop.png`, its last frame, as a poster. `MANIM_QUALITY=l scripts/build.sh`
renders animations at 480p15 for a quick check (`l`, `m`, `h`, `p`, `k`).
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

The same for an animation:

```bash
scripts/preview.sh examples/website/manim_demo.py      # 480p15; add m for 720p30
```

It re-renders on every save of the animation or of `style/`, into
`build/preview/<path>/<name>.mp4` and `<name>.png` (the last frame). Keep the PNG
open in a viewer that reloads to watch the end state as you edit; play the MP4 for
the motion. Plain Manim works too: `uv run manim -pql path/to/animation.py` renders
once and opens the video (its files go to `media/`, which is gitignored).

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

## Writing an animation

```python
from manim import *

import technical_media as tm

tm.setup("kwm")   # loads kwm.sty into Manim's TeX; tm.setup() outside K-WM


class PredictStep(Scene):     # one Scene per file
    def construct(self):
        K = tm.state(r"\K_t")
        P = tm.model(r"\Pm").next_to(K, RIGHT, buff=tm.GAP)
        self.play(FadeIn(K))
        self.play(Create(tm.flow(K, P)), FadeIn(P))
```

`style/technical_media/` is the Python twin of `technical-media.sty`: the same
palette and sizes (converted from TikZ's pt and mm, so a node has the same proportions
as in a figure), and `MathTex` loads the project's `.sty`, so `\K`, `\Khat`, `\Pm`
and friends work exactly as in figures. It has:

| Helper | Same as |
| --- | --- |
| `tm.state`, `tm.action`, `tm.obs`, `tm.loss`, `tm.other` | the pill styles; each returns `VGroup(box, label)` |
| `tm.model` | `tm/model` |
| `tm.flow(a, ..., b)` | `tm/flow`: through any points in between, corners rounded |
| `tm.line(...)`, `tm.aux(...)` | `tm/line`, `tm/aux` |
| `tm.label(tex)` | math with the shared label strut, for text outside a node |
| `tm.PT`, `tm.MM`, `tm.GAP`, `tm.PALETTE`, `tm.INK` | lengths and colors for anything else |

The ends of `tm.flow` can be nodes (met at their edge, like TikZ's `(A) -- (B)`) or
points; points in between are corners, so `tm.flow(a, [P.get_x(), a.get_y(), 0], P)`
is TikZ's `(a) -| (P)`. Change a color or size in both `technical-media.sty` and
`technical_media/__init__.py` so figures and animations stay alike.

## Using figures on the website

After a merge to `master`, CI publishes every render to GitHub Pages:

```
https://andrewmasker.com/technical-media/kwm/website/planning_rollout.svg
```

An animation, with its last frame showing until it plays:

```html
<video src="https://andrewmasker.com/technical-media/examples/website/manim_demo.mp4"
       poster="https://andrewmasker.com/technical-media/examples/website/manim_demo.png"
       autoplay loop muted playsinline></video>
```

(Browsers only autoplay muted video, so keep `muted` with `autoplay`.)

`https://andrewmasker.com/technical-media/` shows an index of every figure.
Pages has to be enabled once: **Settings → Pages → Source: GitHub Actions**.

## Builds

Same as the CV repo:

- **Push to `master`:** CI builds every figure and animation and force-pushes the renders to the
  [`build` branch](https://github.com/AndrewMasker/technical-media/tree/build), whose
  README shows them all (animations as their poster, linked to the MP4), and publishes them to GitHub Pages for the website.
- **Pull request:** CI builds the PR and force-pushes its renders to
  `build-pr-<number>` (linked from the run's summary). That branch is deleted when
  the PR closes. Renders are also attached to every run as the `figures` artifact.

The `build` branches hold one commit with nothing but renders, replaced on every
build, so they never show renders from an older commit. If a figure fails to build,
the failure is listed at the top of the branch's README, and Pages keeps the last
good version so the website never loses a figure.
