import numpy as np
from manim import *

INK = "#222222"
MOVED = "#F4A6A6"
LINE = 3.5
FONT = 28

config.background_color = WHITE
MathTex.set_default(color=INK , font_size=FONT)

laplace_scale = 1.0
num_samples = 200
SEED = 0
DOT = INK

def laplace(x):
    return np.exp(-np.abs(x) / laplace_scale) / (2*laplace_scale)

class RectifiedLaplace(Scene):
    def construct(self):
        ax = Axes(x_range=[-5 , 5 , 1] , y_range=[0,.6,.1] , x_length=10 , y_length=4 , 
                  tips=False , 
                  axis_config={"color":INK , "stroke_width":LINE} , 
                  x_axis_config={"numbers_to_include":range(-4 , 5 , 2) , 
                                 "decimal_number_config":{"color":INK , "num_decimal_places":0}}).shift(.5 * DOWN)
        style={"color":INK , "stroke_width":LINE}
        left=ax.plot(laplace , x_range=[-5 , 0] , **style)
        right=ax.plot(laplace , x_range=[0,5] , **style)
        title=MathTex(r"p(x) = \frac{1}{2}e^{-|x|}").to_corner(UR)

        self.add(ax)
        self.add(left)
        self.add(right)
        self.add(title)

        rng = np.random.default_rng(SEED)
        xs = np.clip(rng.laplace(0 , laplace_scale , num_samples) , -4.9 , 4.9)
        ys = rng.uniform(0 , 1 , num_samples) * laplace(xs)
        dots = VGroup(*[Dot(ax.c2p(x,y) , radius=.035 , color=DOT , fill_opacity=.7) for x , y in zip(xs , ys)])
        self.play(LaggedStart(*[FadeIn(d , scale=.5) for d in dots] , lag_ratio = .01 , run_time=2))
        self.play(FadeOut(left) , FadeOut(right))

        neg = [i for i in range(num_samples) if xs[i] < 0]
        pos = [i for i in range(num_samples) if xs[i] >= 0]
        self.play(*[dots[i].animate.move_to(ax.c2p(0,0)).set_color(MOVED) for i in neg] , run_time=1.5)
        