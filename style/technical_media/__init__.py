"""technical_media: the shared look for every Manim animation in this repo.

The Python twin of ``style/technical-media.sty``: the same palette, sizes and
semantic roles, so an animation looks like the figures next to it. Use it from
any animation with::

    from manim import *
    import technical_media as tm

    tm.setup("kwm")          # K-WM notation; tm.setup() outside K-WM

    class PredictStep(Scene):
        def construct(self):
            K = tm.state(r"\\K_t")
            P = tm.model(r"\\Pm").next_to(K, RIGHT, buff=tm.GAP)
            self.play(FadeIn(K), FadeIn(P), Create(tm.flow(K, P)))

Like the .sty, roles are semantic: pick ``tm.state``/``tm.action``/... by what a
thing IS, never by the color you want. Colors and sizes are set once here; change
them here (and in the .sty) rather than in an animation.

Lengths are TikZ's, converted with ``PT`` and ``MM``: a node drawn here has the
same proportions as the same node in a figure, and TeX text matches too. The
whole scale is set by ``FONT_SIZE``.
"""

from __future__ import annotations

import os
from pathlib import Path

import numpy as np
from manim import (
    DOWN,
    DashedVMobject,
    LEFT,
    RIGHT,
    UP,
    WHITE,
    ManimColor,
    MathTex,
    Mobject,
    RoundedRectangle,
    StealthTip,
    Tex,
    TexTemplate,
    TipableVMobject,
    VGroup,
    config,
)

STYLE_DIR = Path(__file__).resolve().parent.parent  # style/, where the .sty files live

# ---------------------------------------------------------------------------
# Palette: an outline color and a lighter fill for each role (same as the .sty)
# ---------------------------------------------------------------------------
PALETTE: dict[str, tuple[str, str]] = {
    "state":   ("#B4C7DC", "#DEE6F0"),  # beliefs / latent states
    "action":  ("#F4A6A6", "#FBDADA"),  # actions / controls
    "model":   ("#A9D18E", "#DDE9CF"),  # learned models / networks
    "obs":     ("#F5C98F", "#FCEBD3"),  # observations / sensor data
    "loss":    ("#C8B4DE", "#ECE4F4"),  # losses / objectives
    "layer":   ("#86C8CE", "#D7EEF0"),  # learned layers and parameters inside a model
    "fixed":   ("#E2CC6A", "#F8F1D2"),  # parameter-free layers inside a model
    "neutral": ("#C4C4C4", "#EFEFEF"),  # anything else
}
INK = ManimColor("#222222")  # arrows and text
BACKGROUND = WHITE

# ---------------------------------------------------------------------------
# Scale and sizes: change these, not individual animations
# ---------------------------------------------------------------------------
# Manim font size for TeX at the figures' 10pt. 28 makes the frame about 170 mm
# of figure wide, so a figure-sized diagram fills a 16:9 frame.
FONT_SIZE = 28
# One TeX point in Manim units at FONT_SIZE (measured: 10pt is 0.498 units at 48).
PT = 0.498 / 10 * FONT_SIZE / 48
MM = PT * 72.27 / 25.4
EX = 4.3 * PT  # x-height of Computer Modern at 10pt

OUTLINE = 2 * PT        # node outline width
ARROW = 1.2 * PT        # arrow line width
BEND = 6 * PT           # radius of bends in arrows
GAP = 12 * MM           # default spacing between nodes (use as buff=)
VAR_HEIGHT = 8 * MM     # height of a variable pill
VAR_MIN_WIDTH = 10 * MM
VAR_XSEP = 7 * PT       # padding left and right of a label
VAR_RADIUS = 9 * PT
MODEL_SIZE = 13 * MM    # side of a model square
MODEL_RADIUS = 2 * PT
MODEL_SCALE = 20.74 / 10  # \huge at 10pt
TIP_LENGTH = 2.6 * MM
TIP_WIDTH = 2.2 * MM

# Manim's stroke_width is in hundredths of a unit
_STROKE_PER_UNIT = 100


def stroke(length: float) -> float:
    """A line width in Manim units (e.g. ``tm.ARROW``) as a Manim stroke_width."""
    return length * _STROKE_PER_UNIT


# ---------------------------------------------------------------------------
# Setup: TeX with the repo's notation, colors, background
# ---------------------------------------------------------------------------
def _put_style_on_texinputs() -> None:
    # Same as scripts/build.sh and latexmkrc do for the figures: \usepackage{kwm}
    # finds style/kwm.sty with no relative path. The trailing colon keeps TeX's
    # own search path.
    current = os.environ.get("TEXINPUTS", "")
    entry = f"{STYLE_DIR}//:"
    if entry not in current:
        os.environ["TEXINPUTS"] = entry + current


def tex_template(package: str = "technical-media") -> TexTemplate:
    """Manim's TeX template plus ``\\usepackage{<package>}``, so the notation
    macros (``\\K``, ``\\Pm``, ...) work in ``MathTex`` exactly as in figures."""
    _put_style_on_texinputs()
    template = TexTemplate()
    template.add_to_preamble(rf"\usepackage{{{package}}}")
    return template


def setup(package: str = "technical-media") -> None:
    """Call once at the top of an animation, before any Tex.

    ``package`` is the style to load in TeX: ``"kwm"`` for K-WM animations
    (it loads technical-media too), ``"technical-media"`` otherwise.
    """
    config.tex_template = tex_template(package)
    config.background_color = BACKGROUND
    for cls in (MathTex, Tex):
        cls.set_default(color=INK, font_size=FONT_SIZE)


# ---------------------------------------------------------------------------
# Nodes
# ---------------------------------------------------------------------------
# Every label holds the same invisible strut (the .sty's tm/label box: 1.9ex
# high, 0.6ex deep), so a hat or subscript never changes a node's size and
# baselines line up across a row.
_STRUT = r"\rule[-0.6ex]{0pt}{2.5ex}"


def label(tex: str, **kwargs) -> MathTex:
    """Math in the figures' font and color, with the shared strut."""
    return MathTex(_STRUT + tex, **kwargs)


def var(tex: str, role: str = "neutral") -> VGroup:
    """A variable: a pill in ``role``'s colors around math ``tex``.

    Returns ``VGroup(box, label)``; animate the parts as ``node[0]``/``node[1]``.
    """
    draw, fill = PALETTE[role]
    text = label(tex)
    box = RoundedRectangle(
        width=max(VAR_MIN_WIDTH, text.width + 2 * VAR_XSEP),
        height=VAR_HEIGHT,
        corner_radius=VAR_RADIUS,
        stroke_color=draw,
        stroke_width=stroke(OUTLINE),
        fill_color=fill,
        fill_opacity=1,
    )
    text.move_to(box)
    return VGroup(box, text)


def state(tex: str) -> VGroup:
    """Beliefs, latent states (tm/state)."""
    return var(tex, "state")


def action(tex: str) -> VGroup:
    """Actions, controls (tm/action)."""
    return var(tex, "action")


def obs(tex: str) -> VGroup:
    """Observations, sensor data (tm/obs)."""
    return var(tex, "obs")


def loss(tex: str) -> VGroup:
    """Losses, objectives (tm/loss)."""
    return var(tex, "loss")


def other(tex: str) -> VGroup:
    """Anything else (tm/other)."""
    return var(tex, "neutral")


def model(tex: str) -> VGroup:
    """A learned model: a square holding one calligraphic capital (tm/model)."""
    draw, fill = PALETTE["model"]
    box = RoundedRectangle(
        width=MODEL_SIZE,
        height=MODEL_SIZE,
        corner_radius=MODEL_RADIUS,
        stroke_color=draw,
        stroke_width=stroke(OUTLINE),
        fill_color=fill,
        fill_opacity=1,
    )
    text = MathTex(tex).scale(MODEL_SCALE).move_to(box)
    return VGroup(box, text)


# ---------------------------------------------------------------------------
# Arrows
# ---------------------------------------------------------------------------
class Path(TipableVMobject):
    """A line through ``points`` whose every corner is rounded with radius
    ``BEND`` (the repo's rule: no sharp corners, splits or merges)."""

    def __init__(self, *points, bend: float = BEND, **kwargs):
        kwargs.setdefault("stroke_color", INK)
        kwargs.setdefault("stroke_width", stroke(ARROW))
        super().__init__(**kwargs)
        pts = [np.asarray(p, dtype=float) for p in points]
        self.start_new_path(pts[0])
        for prev, corner, nxt in zip(pts, pts[1:], pts[2:]):
            a, b = corner - prev, nxt - corner
            r = min(bend, np.linalg.norm(a) / 2, np.linalg.norm(b) / 2)
            if np.linalg.norm(np.cross(a, b)) < 1e-9 or r <= 0:  # straight: no bend
                self.add_line_to(corner)
                continue
            self.add_line_to(corner - a / np.linalg.norm(a) * r)
            self.add_quadratic_bezier_curve_to(corner, corner + b / np.linalg.norm(b) * r)
        self.add_line_to(pts[-1])

    def reset_endpoints_based_on_tip(self, tip, at_start):
        # Manim's default rescales the whole path to make room for the tip, which
        # skews a path with bends. Shorten only the end segment (always straight).
        if at_start:
            a, b = self.points[0], self.points[3]
            self.points[0:4] = [tip.base, *(tip.base + (b - tip.base) * t for t in (1 / 3, 2 / 3)), b]
        else:
            a = self.points[-4]
            self.points[-4:] = [a, *(a + (tip.base - a) * t for t in (1 / 3, 2 / 3)), tip.base]
        return self

    def add_arrowhead(self) -> "Path":
        self.add_tip(tip_shape=StealthTip, tip_length=TIP_LENGTH, tip_width=TIP_WIDTH)
        self.tip.set_fill(self.get_stroke_color(), opacity=1)
        self.tip.set_stroke(width=0)
        return self


def _endpoint(p, toward) -> np.ndarray:
    """A point as given, or a mobject's border point facing ``toward``."""
    if isinstance(p, Mobject):
        target = toward.get_center() if isinstance(toward, Mobject) else np.asarray(toward, float)
        direction = target - p.get_center()
        # Snap to the nearest axis, like TikZ's -- / -| between nodes in a row
        direction = RIGHT * np.sign(direction[0]) if abs(direction[0]) >= abs(direction[1]) \
            else UP * np.sign(direction[1])
        return p.get_critical_point(direction) if not np.allclose(direction, 0) else p.get_center()
    return np.asarray(p, dtype=float)


def _points(stops) -> list[np.ndarray]:
    if len(stops) < 2:
        raise ValueError("a line needs a start and an end")
    first = _endpoint(stops[0], stops[1])
    last = _endpoint(stops[-1], stops[-2])
    middle = [np.asarray(p, float) for p in stops[1:-1]]
    return [first, *middle, last]


def line(*stops, **kwargs) -> Path:
    """A line with no arrowhead (tm/line), e.g. a branch that merges into a flow.

    ``stops`` are points or mobjects; a mobject at either end is met at its
    border. Corners in between are rounded.
    """
    return Path(*_points(stops), **kwargs)


def flow(*stops, **kwargs) -> Path:
    """The main arrow (tm/flow): ``line`` with a stealth arrowhead at the end."""
    return line(*stops, **kwargs).add_arrowhead()


def aux(*stops, **kwargs) -> VGroup:
    """A dashed arrow for training-only or feedback paths (tm/aux).

    Returns ``VGroup(dashes, arrowhead)``.
    """
    path = flow(*stops, **kwargs)
    tip = path.tip
    path.remove(tip)  # not pop_tips(): that rescales the path, skewing its bends
    dashes = DashedVMobject(path, num_dashes=max(2, round(path.get_arc_length() / (3 * MM))))
    return VGroup(dashes, tip)


__all__ = [
    "PALETTE", "INK", "BACKGROUND", "FONT_SIZE", "PT", "MM", "EX",
    "OUTLINE", "ARROW", "BEND", "GAP", "stroke",
    "tex_template", "setup", "label",
    "var", "state", "action", "obs", "loss", "other", "model",
    "Path", "line", "flow", "aux",
]
