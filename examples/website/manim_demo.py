"""A short check that the Manim pipeline works: the shared style, K-WM notation in
TeX, rounded bends, a dashed path, and the build's video and poster. Delete it once real
animations exist."""

from manim import *

import technical_media as tm

tm.setup("kwm")


class ManimDemo(Scene):
    def construct(self):
        K = tm.state(r"\K_t")
        P = tm.model(r"\Pm").next_to(K, RIGHT, buff=tm.GAP)
        Kh = tm.state(r"\Khat_{t+1}").next_to(P, RIGHT, buff=tm.GAP)
        a = tm.action(r"\act_t").next_to(K, DOWN, buff=tm.GAP)
        VGroup(K, P, Kh, a).move_to(ORIGIN)

        k_to_p = tm.flow(K, P)
        p_to_kh = tm.flow(P, Kh)
        # the action turns up into P with a rounded corner (no sharp bends)
        a_to_p = tm.flow(a, [P.get_center()[0], a.get_center()[1], 0], P)

        self.play(FadeIn(K, shift=0.2 * RIGHT))
        self.play(Create(k_to_p), FadeIn(P))
        self.play(FadeIn(a, shift=0.2 * UP), Create(a_to_p))
        self.play(Create(p_to_kh), TransformFromCopy(K, Kh))
        # a feedback path: dashed, over the top with two rounded corners
        top = K.get_top()[1] + tm.GAP / 2
        back = tm.aux(Kh, [Kh.get_center()[0], top, 0], [K.get_center()[0], top, 0], K)
        self.play(Create(back))
        self.wait()
