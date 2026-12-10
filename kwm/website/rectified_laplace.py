import colorsys

import numpy as np
from manim import *

import technical_media as tm

tm.setup()

INK = tm.INK
LINE = tm.stroke(tm.ARROW)
# The distribution starts in the K bubbles' blue and ends in the palette's red:
# a light outline, a lighter fill, and a dark shade for samples, spike and text.
BLUE_LINE, BLUE_FILL = tm.PALETTE["state"]
RED_LINE, RED_FILL = tm.PALETTE["action"]

laplace_scale = 1.0
num_samples = 200
SEED = 0


def shade(color, lightness, saturation=None):
    """``color`` with its hue kept and its lightness (and, if given, saturation)
    set, each 0-1."""
    h, _, s = colorsys.rgb_to_hls(*ManimColor(color).to_rgb())
    return ManimColor.from_rgb(colorsys.hls_to_rgb(h, lightness, saturation or s))


# The dark shades: lightness 0.45, and the red at the blue's saturation (the
# palette's red is much more saturated, so its dark shade would glare).
_, _, BLUE_SATURATION = colorsys.rgb_to_hls(*ManimColor(BLUE_LINE).to_rgb())
BLUE_DARK = shade(BLUE_LINE, 0.45)
RED_DARK = shade(RED_LINE, 0.45, BLUE_SATURATION)

def laplace(x):
    return np.exp(-np.abs(x) / laplace_scale) / (2*laplace_scale)

class RectifiedLaplace(Scene):
    def construct(self):
        ax = Axes(x_range=[-5 , 5 , 1] , y_range=[0,.6,.1] , x_length=10 , y_length=4 , 
                  tips=False , 
                  axis_config={"color":INK , "stroke_width":LINE} , 
                  x_axis_config={"numbers_to_include":range(-4 , 5 , 2) , 
                                 "decimal_number_config":{"color":INK , "num_decimal_places":0}}).shift(.9 * DOWN)   # low in the frame, to leave room for the delta column
        style={"color":INK , "stroke_width":LINE}
        # The density morphs as the samples move. squeeze runs from 1 to 0: the
        # negative half is squeezed toward x = 0 by that factor and stretched up
        # by its inverse, which keeps its area (probability 1/2). That is exactly
        # the density of the negative samples as they slide in, and at 0 it is a
        # Dirac delta. Its height is capped at the column's (6 units on screen),
        # so the spike ends as a line that tall.
        squeeze = ValueTracker(1.0)
        column_height = 6.0                                    # screen units
        cap = column_height / (ax.c2p(0, 1)[1] - ax.c2p(0, 0)[1])   # in y units
        u_left = np.linspace(-5, 0, 300)    # the negative half, before squeezing

        def color(blue, red):
            """The color partway from blue to red, as far as the squeeze has gone."""
            return ManimColor(blue).interpolate(ManimColor(red), 1 - squeeze.get_value())
        x_right = np.linspace(0, 5, 300)

        def outline_points():
            k = max(squeeze.get_value(), 1e-6)
            left = [ax.c2p(k * u, min(laplace(u) / k, cap)) for u in u_left]
            right = [ax.c2p(x, laplace(x)) for x in x_right]
            return left + right   # from the left end's top, down to 0.5, then right

        # the density, drawn like a K bubble: light outline, lighter fill. Round
        # joins: with sharp (mitered) ones, the very acute corner at the top of
        # the step that opens at x = 0 throws a thin spike far above the peak.
        def outline():
            return VMobject(stroke_color=color(BLUE_LINE, RED_LINE),
                            stroke_width=tm.stroke(tm.OUTLINE),
                            joint_type=LineJointType.ROUND) \
                .set_points_as_corners(outline_points())

        def fill():
            k = max(squeeze.get_value(), 1e-6)
            floor = [ax.c2p(5, 0), ax.c2p(-5 * k, 0)]
            return Polygon(*outline_points(), *floor, fill_color=color(BLUE_FILL, RED_FILL),
                           fill_opacity=1, stroke_width=0)

        # The spike's lower part: the outline only runs from the spike's top down
        # to where the right half starts (1/2), so this stem grows up from the
        # axis to meet it, and the delta stands on the axis. It grows only in the
        # last tenth of the squeeze, when the negative half is already nearly a
        # line, so it never shows as a line across the inside of the shape.
        def stem():
            grown = np.clip(1 - squeeze.get_value() / 0.1, 0, 1)
            return Line(ax.c2p(0, 0), ax.c2p(0, 0.5 * grown + 1e-6),
                        stroke_color=color(BLUE_LINE, RED_LINE), stroke_width=tm.stroke(tm.OUTLINE))

        pdf_outline = always_redraw(outline)
        pdf_stem = always_redraw(stem)
        pdf_fill = always_redraw(fill)
        # What's on screen, in words, left of where the spike will be, and its
        # density as an equation, right of it, both on one baseline. Each is
        # centered halfway between the frame's edge and its middle, before and
        # after. At the change, "Laplace" and "p(x) =" slide over as a whole to
        # make room for what's written next to them; no letters are rearranged.
        label_size = 44
        equation_size = 40
        baseline = ax.c2p(0, 0)[1] + 4.0      # screen height of the text baseline
        quarter = config.frame_width / 4      # halfway from the middle to an edge

        def sit_on_baseline(mob, glyph):
            """Shift mob up or down so that glyph (one of its letters that sits on
            the baseline, like L or x) does."""
            return mob.shift((baseline - glyph.get_bottom()[1]) * UP)

        laplace_label = Tex("Laplace", font_size=label_size, color=BLUE_DARK).set_x(-quarter)
        sit_on_baseline(laplace_label, laplace_label[0][0])                # L
        # the final label: a copy of "Laplace" with "Rectified" in front, centered
        laplace_after = laplace_label.copy()
        rectified_word = Tex("Rectified", font_size=label_size, color=RED_DARK)
        rectified_word.next_to(laplace_after, LEFT, buff=0.15)             # a word space
        sit_on_baseline(rectified_word, rectified_word[0][0])              # R
        rectified_label = VGroup(rectified_word, laplace_after)
        rectified_label.shift((-quarter - rectified_label.get_x()) * RIGHT)

        # (on x >= 0, e^{-|x|} is e^{-x}, so that term carries over unchanged).
        # The equation stays in ink throughout: in red it's harder to read.
        laplace_pdf = MathTex(r"p(x) =", r"\frac{1}{2}e^{-|x|}", font_size=equation_size,
                              color=INK)
        rectified_pdf = MathTex(r"p(x) =", r"\frac{1}{2}\delta(x)", r"+", r"\frac{1}{2}e^{-|x|}",
                                r",\; x \ge 0", font_size=equation_size, color=INK)
        for eq in (laplace_pdf, rectified_pdf):
            eq.set_x(quarter)
            sit_on_baseline(eq, eq[0][2])                                  # the x of p(x)

        # fill under the axes (so the axis lines stay on top), curve over them
        self.add(pdf_fill)
        # only the x-axis is drawn: a y-axis would sit right on the delta at 0.
        # ax still places everything in (x, y) through c2p.
        # The axis is drawn over everything (curve, samples, spike), so its line
        # and ticks always show.
        ax.x_axis.set_z_index(1)
        self.add(ax.x_axis)
        self.add(pdf_outline, pdf_stem)
        self.add(laplace_label, laplace_pdf)

        rng = np.random.default_rng(SEED)
        xs = np.clip(rng.laplace(0 , laplace_scale , num_samples) , -4.9 , 4.9)
        fractions = rng.uniform(0 , 1 , num_samples)   # how far up under the curve
        ys = fractions * laplace(xs)
        dots = VGroup(*[Dot(ax.c2p(x,y) , radius=.035 , color=BLUE_DARK , fill_opacity=1) for x , y in zip(xs , ys)])
        self.play(LaggedStart(*[FadeIn(d , scale=.5) for d in dots] , lag_ratio = .01 , run_time=2))

        neg = [i for i in range(num_samples) if xs[i] < 0]
        pos = [i for i in range(num_samples) if xs[i] >= 0]
        # The negative samples ride along with the squeezed density: each keeps
        # its x scaled by the squeeze and stays the same fraction of the way up
        # under the curve. They end on the spike at random heights, scattered
        # like the cloud, since those fractions are random. Every sample shifts
        # to red with the density.
        def follow(i):
            def update(dot):
                dot.set_color(color(BLUE_DARK, RED_DARK))
                if xs[i] < 0:
                    k = max(squeeze.get_value(), 1e-6)
                    dot.move_to(ax.c2p(k * xs[i], fractions[i] * min(laplace(xs[i]) / k, cap)))
            return update

        for i, dot in enumerate(dots):
            dot.add_updater(follow(i))
        # the label has no updaters, so it is animated to red alongside
        self.play(squeeze.animate.set_value(0),
                  laplace_label.animate.set_color(RED_DARK), run_time=2.5)
        for dot in dots:
            dot.clear_updaters()

        # The light outline now runs up the spike to its very top, where it would
        # peek out past the dark arrow's point. So swap it for the same shape in
        # two pieces, the right half and the light spike, and fade the light
        # spike out while the dark one is drawn over it.
        light = {"stroke_color": RED_LINE, "stroke_width": tm.stroke(tm.OUTLINE)}
        right_outline = VMobject(joint_type=LineJointType.ROUND, **light) \
            .set_points_as_corners([ax.c2p(x, laplace(x)) for x in x_right])
        light_spike = Line(ax.c2p(0, 0), ax.c2p(0, cap), **light)
        self.remove(pdf_outline, pdf_stem)
        self.add(right_outline, light_spike)

        # with the density in its rectified shape, the samples have done their job.
        # The spike is redrawn heavier, in the samples' dark red, and labeled
        # with its share of the probability.
        # It ends in an arrowhead, the usual mark of a delta; the head is scaled
        # up from tm's (sized for 1.2pt arrows) to suit this heavier line.
        spike_top = ax.c2p(0, cap)
        spike = tm.Path(ax.c2p(0, 0), spike_top, stroke_color=RED_DARK,
                        stroke_width=tm.stroke(2 * tm.OUTLINE))
        spike.add_tip(tip_shape=StealthTip, tip_length=2 * tm.TIP_LENGTH, tip_width=2 * tm.TIP_WIDTH)
        spike.tip.set_fill(RED_DARK, opacity=1).set_stroke(width=0)
        # the label is in ink, like the equation
        mass = MathTex(r"\tfrac{1}{2}\,\delta(x)", font_size=label_size, color=INK) \
            .next_to(spike_top, RIGHT, buff=0.35).align_to(spike_top, UP)   # clear of the arrowhead
        # As the spike comes in, "Laplace", "p(x) =" and 1/2 e^{-|x|} slide to
        # where they sit in the final text; then the rest is written around them.
        old_rhs, new_term = laplace_pdf[1], rectified_pdf[3]
        self.play(FadeOut(dots), Create(spike), FadeOut(light_spike),
                  laplace_label.animate.move_to(laplace_after),
                  laplace_pdf[0].animate.move_to(rectified_pdf[0]),
                  old_rhs.animate.shift((new_term.get_left()[0] - old_rhs.get_left()[0]) * RIGHT))
        self.play(Write(mass), Write(rectified_word),
                  Write(rectified_pdf[1]), Write(rectified_pdf[2]), Write(rectified_pdf[4]))
        # hold the result: on the page the video loops, so this is what people read
        self.wait(4)
