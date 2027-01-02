"""The 3D models of Aquarium Empire.  Blender -b --factory-startup -P tools/build_models.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../addons/bt_engine/tools")
from models_common import *

WOOD, PALE, CREAM, STEEL = '#b9784a', '#e2b47a', '#fff1d6', '#cdd5da'
bit(); cloud(); slab(); disc(); star(); rock('rock', ('#5f6f86', '#a3b2c4')); lamp()

# ---- the animals: they look to +Z and swim round their own middle, about one unit long ----
def body(name, parts, edge=.3, voxel=.035, soft=5):
    m = Model(name, ground=False, ao=.5); m.blob(parts, voxel=voxel, ratio=.5, edge=edge, soft=soft); return m
def eye(m, x, y, z, r=.055):
    for k in (-1, 1): m.ball(r * 1.5, (x * k, y, z), '#ffffff', mat=SHINY); m.ball(r, (x * k * 1.22, y, z + r * .55), '#15151c', mat=SHINY); m.ball(r * .35, (x * k * 1.5, y + r * .5, z + r * .9), '#ffffff', mat=GLOW, n=1)
def fin(m, pts, at, c, r=(0, 90, 0), th=.025, joint=None): m.poly(pts, th, at, c, r=r, joint=joint, bevel=.008)
def side_fins(m, x, y, z, c, l=.2, w=.11):
    for k in (-1, 1): m.ball((l, .018, w), (x * k + l * .7 * k, y, z), c, r=(0, 28 * k, -24 * k), joint=wing(k, x * k, y))
def tailfin(m, c, z=-.42, h=.3, l=.3, fork=.1, amount=1.1):
    # Two soft lobes that wag, and what joins them to the body.
    m.ball((.035, h * .34, l * .5), (0, 0, z - l * .12), c, joint=tail(amount, 0, z + .3))
    for k in (-1, 1): m.ball((.028, h * .62, l * .52), (0, k * h * .48, z - l * .5), c, r=(38 * k, 0, 0), joint=tail(amount, 0, z + .3))
T = tail(.7, 0, .0)
m = body('goldfish', [((0, 0, .1), (.24, .29, .33), '#ff8a1e'), ((0, -.1, .14), (.17, .19, .24), '#ffd98a'), ((0, .02, -.22), (.1, .13, .24), '#ff7a14')]); eye(m, .18, .07, .3); tailfin(m, ('#ff7a14', '#ffc04a'), h=.36, l=.38); side_fins(m, .17, -.08, .1, '#ffb040'); m.ball((.025, .17, .2), (0, .3, .02), '#ff9a30', r=(-18, 0, 0)); m.ball((.022, .1, .12), (0, -.25, -.12), '#ffb040')
m = body('guppy', [((0, 0, .14), (.12, .14, .3), '#8fd6e8'), ((0, 0, -.14), (.07, .09, .22), '#4a8fe0')]); eye(m, .09, .04, .34, .045); [m.ball((.022, .2, .24), (0, k * .15, -.45), c, r=(30 * k, 0, 0), joint=tail(1.3, 0, -.1)) for k, c in ((-1, '#ff5a8a'), (1, '#ffb02a'), (0, '#ff7a4a'))]; m.ball((.02, .15, .14), (0, .18, -.02), '#ff5a8a', r=(-30, 0, 0)); side_fins(m, .09, -.05, .12, '#bff0ff', .12, .07)
m = body('angelfish', [((0, 0, .3), (.1, .17, .16), '#f6f2e6'), ((0, 0, .14), (.11, .3, .09), '#3a3a48'), ((0, 0, .0), (.11, .33, .1), '#f6f2e6'), ((0, 0, -.14), (.09, .28, .08), '#3a3a48'), ((0, 0, -.28), (.06, .16, .12), '#f6d66a')], edge=.08); eye(m, .07, .05, .36, .045); m.tube([(0, .28, .02), (0, .52, -.14), (0, .78, -.34)], [.06, .04, .008], '#f6d66a', joint=tail(.3, 0, .1)); m.tube([(0, -.28, .02), (0, -.5, -.12), (0, -.74, -.3)], [.06, .04, .008], '#f6d66a', joint=tail(.3, 0, .1)); tailfin(m, '#fff3c0', z=-.34, h=.24, l=.22); [m.tube([(.04 * k, -.2, .2), (.05 * k, -.5, .1)], [.014, .004], '#ffffff') for k in (-1, 1)]
m = body('clownfish', [((0, 0, .38), (.14, .16, .15), '#ff7a1a'), ((0, 0, .22), (.17, .2, .05), '#ffffff'), ((0, 0, .09), (.18, .22, .1), '#ff7a1a'), ((0, 0, -.05), (.17, .21, .05), '#ffffff'), ((0, 0, -.17), (.13, .17, .1), '#ff7a1a'), ((0, 0, -.28), (.09, .12, .04), '#ffffff'), ((0, 0, -.35), (.07, .1, .08), '#ff7a1a')], edge=.05, voxel=.03); eye(m, .11, .06, .42, .05); tailfin(m, '#ff8a2a', z=-.36, h=.2, l=.2); m.ball((.022, .1, .25), (0, .2, .02), '#ff8a2a'); m.ball((.022, .09, .12), (0, -.2, -.14), '#ff8a2a'); side_fins(m, .14, -.06, .14, '#ff8a2a', .15, .1)
m = Model('seahorse', ground=False, ao=.5); m.tube([(0, .36, .06), (0, .22, -.02), (0, .0, .02), (0, -.2, .0), (0, -.38, -.1), (0, -.46, .04), (0, -.36, .1), (0, -.32, .02)], [.07, .09, .14, .1, .06, .04, .03, .015], ('#ffb02a', '#ffd86a'), n=12, joint=sway(.4, -.4)); m.ball((.1, .11, .13), (0, .4, .1), '#ffc84a'); m.tube([(0, .37, .18), (0, .33, .34)], [.05, .035], '#ffc84a'); eye(m, .075, .43, .15, .035); [m.ball((.03, .035, .03), (0, .5 - i * .1, -.02 - .05 * min(i, 2)), '#ff8a2a', n=1) for i in range(5)]; m.ball((.015, .12, .1), (0, .02, -.16), '#ffe9a8', joint=tail(1.6, 0, -.08)); [m.ring(.125 - abs(i - 1) * .02, .012, (0, .12 - i * .1, .02), '#ff9a2a', r=(90, 0, 0), n=14, m=5) for i in range(4)]
m = body('tang', [((0, 0, .1), (.11, .28, .32), '#2466e8'), ((0, .05, -.06), (.113, .12, .22), '#141a4a'), ((0, 0, -.3), (.05, .1, .12), '#2466e8')], edge=.1); eye(m, .08, .1, .3, .05); tailfin(m, '#ffd21e', z=-.36, h=.26, l=.26); m.ball((.02, .09, .3), (0, .27, 0), '#1a3a9a'); m.ball((.02, .09, .26), (0, -.27, -.02), '#1a3a9a'); side_fins(m, .09, -.03, .14, '#ffd21e', .15, .09)
m = body('pufferfish', [((0, .02, 0), (.34, .34, .36), '#e8b84a'), ((0, -.12, .04), (.29, .25, .3), '#fff6e0'), ((0, .02, -.36), (.1, .1, .14), '#e8b84a')]); eye(m, .2, .14, .26, .075); m.ball((.07, .05, .04), (0, -.02, .36), '#f2a08a'); tailfin(m, '#ffd98a', z=-.42, h=.2, l=.2); side_fins(m, .3, 0, .04, '#ffd98a', .14, .11)
for i in range(46):
    y = 1 - (i + .5) / 23; a = i * 2.4; q = math.sqrt(max(0, 1 - y * y)); d = Vector((q * math.cos(a), y, q * math.sin(a)))
    if d.z < .72: m.tube([tuple(d * .31), tuple(d * .45)], [.022, .002], '#8a5a2a' if d.y > 0 else '#ffffff', n=5)
m = Model('jellyfish', ground=False, ao=.25); m.lathe([(0, .32), (.14, .3), (.27, .2), (.34, .05), (.33, -.03), (.26, .0), (0, .08)], (0, 0, 0), ('#ff9ad8', '#d6a4ff'), n=24, mat=SHINY); m.ball((.15, .1, .15), (0, .1, 0), '#ffe0fa', mat=GLOW)
for i in range(10): a = i * math.tau / 10; x, z = .27 * math.cos(a), .27 * math.sin(a); m.tube([(x, 0, z), (x * 1.06, -.25, z * 1.06), (x * .9, -.5, z * .9), (x, -.72 - .1 * (i % 2), z)], [.018, .016, .012, .003], '#ffc0ec', n=5, joint=tail(.0, 0, 0) if 0 else (4, -2.5, -1, 0))
for i in range(4): a = i * math.tau / 4 + .4; x, z = .1 * math.cos(a), .1 * math.sin(a); m.tube([(x, .05, z), (x * 1.5, -.2, z), (x, -.45, z * 1.4)], [.05, .045, .01], '#fff0ff', n=6, joint=(4, -2, -1, 0))
for a in range(0, 360, 45): m.ball(.022, (.25 * math.cos(math.radians(a)), .21, .25 * math.sin(math.radians(a))), '#ffffff', mat=GLOW, n=1)
m = body('octopus', [((0, .2, -.06), (.25, .3, .26), '#e8603a'), ((0, .0, .02), (.22, .16, .2), '#f08a5a')]); eye(m, .12, .1, .2, .06); [m.ball((.03, .02, .02), (.12 * math.cos(i * 2.1), .42 + .03 * math.sin(i), .1 * math.sin(i * 2.1)), '#ffb08a', n=1) for i in range(5)]
for i in range(8): a = i * math.tau / 8 + .2; f = lambda d, y: (math.cos(a) * d, y, math.sin(a) * d); m.tube([f(.12, -.04), f(.27, -.14), f(.4, -.3), f(.46, -.42), f(.38, -.48)], [.075, .06, .042, .026, .008], ('#ffb08a', '#e8603a'), n=8, joint=(4, -3, -1, 0))
m = Model('turtle', ground=False, ao=.6); m.ball((.34, .2, .4), (0, 0, 0), ('#3f7a3a', '#8fbf52'), cut=-.1); m.ball((.31, .1, .37), (0, -.03, 0), '#f6e6b0'); m.ring(.34, .035, (0, -.01, 0), '#c8a84a', r=(90, 0, 0), n=20, m=6)
for x, z in ((0, 0), (0, .22), (0, -.22), (.19, .12), (-.19, .12), (.19, -.12), (-.19, -.12)): m.cyl(.095, .03, (x, .2 * math.sqrt(max(.05, 1 - (x / .34) ** 2 - (z / .4) ** 2)) - .015, z), '#2f5a2c', n=6, bevel=.01, r=(z * 60, 0, -x * 90))
m.ball((.12, .11, .16), (0, .05, .5), '#9ccf6a'); eye(m, .075, .09, .56, .035)
for k in (-1, 1): m.ball((.3, .03, .12), (.48 * k, -.02, .2), ('#7ab04a', '#b6e07a'), r=(0, 24 * k, 0), joint=wing(k, .28 * k, 0)); m.ball((.15, .03, .09), (.3 * k, -.03, -.36), '#8fbf52', r=(0, -40 * k, 0), joint=wing(-k * .6, .2 * k, 0))
m = Model('manta', ground=False, ao=.5); m.blob([((0, 0, .02), (.2, .09, .34), '#33465f'), ((.17, 0, .02), (.2, .05, .2), '#33465f'), ((-.17, 0, .02), (.2, .05, .2), '#33465f'), ((0, -.05, .04), (.17, .06, .28), '#f0f4f8')], voxel=.03, ratio=.5, edge=.15)
for k in (-1, 1):
    m.blob([((.3 * k, 0, .03), (.18, .035, .19), '#33465f'), ((.46 * k, 0, -.02), (.14, .028, .11), '#33465f'), ((.58 * k, 0, -.08), (.07, .02, .05), '#5a7494')], voxel=.022, ratio=.5, joint=wing(k, .14 * k, 0)); m.ball((.035, .03, .1), (.11 * k, -.01, .38), '#33465f'); m.ball((.09, .012, .05), (.17 * k, .055, .12), '#f0f4f8', r=(0, 30 * k, 0))
eye(m, .16, .03, .27, .028); m.tube([(0, .01, -.28), (0, .01, -.55), (0, 0, -.85)], [.03, .015, .004], '#26364a', joint=tail(.5, 0, -.25))
m = body('whaleshark', [((0, 0, .26), (.16, .12, .22), '#3f6a8c'), ((0, .01, .05), (.17, .15, .3), '#3f6a8c'), ((0, 0, -.22), (.09, .09, .26), '#3f6a8c'), ((0, -.07, .12), (.13, .08, .32), '#eaf2f6')], edge=.15); eye(m, .135, .01, .38, .02); m.ball((.11, .012, .02), (0, -.02, .475), '#26384a')
for i in range(70):
    a = math.radians(18 + (i * 61) % 145); z = .4 - (i * .0113); w = .168 if z > -.05 else .168 - (-.05 - z) * .2; h = .148 if z > -.05 else .148 - (-.05 - z) * .2; m.ball((.011, .011, .011), (w * math.cos(a), h * math.sin(a) + .005, z), '#ffffff', n=1, cut=None)
m.ball((.018, .11, .09), (0, .18, -.06), '#33566f', r=(-35, 0, 0)); [m.ball((.17, .016, .07), (.25 * k, -.06, .12), '#33566f', r=(0, 25 * k, -14 * k), joint=wing(k * .5, .13 * k, -.05)) for k in (-1, 1)]; tailfin(m, '#33566f', z=-.42, h=.24, l=.2, amount=.9)
m = body('small', [((0, 0, 0), (.1, .16, .36), '#ffffff')]); m.eyes(.085, .05, .22, .04); tailfin(m, '#ffffff', z=-.26, h=.2, l=.2)
m = body('whale', [((0, 0, .15), (.22, .2, .36), '#4a7fb0'), ((0, .02, -.25), (.1, .09, .28), '#4a7fb0'), ((0, -.1, .2), (.19, .12, .3), '#e8f2f8')], edge=.12); m.eyes(.2, 0, .32, .022); [m.ball((.17, .018, .08), (.12 * k, .04, -.54), '#3a6a98', r=(0, 30 * k, 0), joint=wing(k * .6, 0, .04)) for k in (-1, 1)]; [m.ball((.15, .02, .07), (.26 * k, -.1, .1), '#3a6a98', r=(0, 30 * k, -20 * k), joint=wing(k * .5, .18 * k, -.08)) for k in (-1, 1)]

# ---- helpers on the sand, about one unit high ----
G = ('#2f8f4a', '#a4e06a')
m = Model('plant', ao=.4)
for i in range(7): a = i * 2.4; x, z = .13 * math.cos(a), .13 * math.sin(a); h = .7 + .12 * (i % 4); m.tube([(x, 0, z), (x * 1.5, h * .4, z * 1.5), (x * 1.9, h * .75, z * 1.9), (x * 2.5, h, z * 2.5)], [.03, .075, .06, .006], G, n=6, joint=sway(4))
m = Model('seagrass', ao=.4); [m.tube([(x, 0, z), (x * 1.1, h * .5, z * 1.1), (x * 1.3, h, z * 1.3)], [.035, .03, .004], ('#3a9a6a', '#8fe08a'), n=5, joint=sway(5)) for x, z, h in [(.22 * math.cos(i * 2.4) * (.3 + i % 3 * .3), .22 * math.sin(i * 2.4) * (.3 + i % 3 * .3), .6 + .1 * (i % 5)) for i in range(14)]]
m = Model('kelp', ao=.4); m.tube([(0, 0, 0), (.08, 1.2, 0), (-.06, 2.4, .05), (.05, 3.6, 0)], [.05, .045, .035, .02], '#3f7a3a', joint=sway(3)); [m.ball((.24, .03, .09), (.2 * (1 if i % 2 else -1), .4 + i * .3, 0), ('#4a9a3a', '#9ad05a'), r=(0, i * 50, 30 * (1 if i % 2 else -1)), joint=sway(3)) for i in range(11)]
m = Model('snail'); m.ball((.13, .07, .3), (0, .07, .05), '#f0c890'); m.ball((.09, .1, .1), (0, .18, .3), '#f0c890'); [m.tube([(.04 * k, .25, .33), (.08 * k, .4, .38)], [.018, .014], '#f0c890') for k in (-1, 1)]; m.eyes(.08, .42, .38, .03)
m.ring(.13, .1, (0, .3, -.06), '#c8642c', r=(0, 90, 0), n=18, m=8); m.ball((.11, .1, .1), (0, .3, -.06), '#ffc46a'); m.ring(.06, .05, (.06, .3, -.06), '#e88a3a', r=(0, 90, 0), n=12, m=6); m.ring(.06, .05, (-.06, .3, -.06), '#e88a3a', r=(0, 90, 0), n=12, m=6)
m = Model('shrimp'); m.tube([(0, .2, .25), (0, .28, .05), (0, .26, -.16), (0, .14, -.3), (0, .05, -.3)], [.09, .11, .09, .06, .03], '#ff6a5a', n=10); [m.ring(.1 - i * .01, .014, (0, .27 - i * .015, .05 - i * .1), '#ffffff', r=(0, 0, 0), n=12, m=5) for i in range(3)]; m.eyes(.07, .28, .3, .03); [m.tube([(.03 * k, .26, .32), (.2 * k, .44, .6), (.3 * k, .36, .85)], [.01, .008, .003], '#ffffff', n=4, joint=sway(3)) for k in (-1, 1)]; [m.tube([(.06 * k, .18, z), (.15 * k, .09, z + .03), (.17 * k, 0, z + .05)], [.018, .014, .005], '#ffb0a0', n=5, joint=leg(k * (1 if i % 2 else -1), .18, z)) for i, z in enumerate((.18, .06, -.06)) for k in (-1, 1)]
m = Model('starfish'); [m.ball((.12, .07, .26), (.19 * math.sin(a), .05, .19 * math.cos(a)), ('#ff7a4a', '#ffb06a'), r=(0, math.degrees(a), 0)) for a in [i * math.tau / 5 for i in range(5)]]; m.ball((.15, .1, .15), (0, .06, 0), '#ff9a5a'); [m.ball(.022, (.1 * i * math.sin(a), .13 - i * .012, .1 * i * math.cos(a)), '#fff0d0', n=1) for a in [i * math.tau / 5 for i in range(5)] for i in (1, 2, 3)]; m.eyes(.05, .15, .06, .025)
def coral(name, c, tips):
    m = Model(name, ao=.8); R = random.Random(5)
    def grow(p, d, l, r, n):
        q = p + d * l; m.tube([tuple(p), tuple((p + q) / 2 + Vector((R.uniform(-.02, .02), 0, R.uniform(-.02, .02)))), tuple(q)], [r, r * .9, r * .78], c, n=7)
        if n == 0: m.ball(r * 1.05, tuple(q), tips); return
        for k in range(2 + (n == 3)): a = R.uniform(0, 6.28); grow(q, (d * .75 + Vector((math.cos(a) * .7, .35, math.sin(a) * .7))).normalized(), l * .8, r * .76, n - 1)
    grow(Vector((0, -.03, 0)), Vector((0, 1, 0)), .26, .1, 3); return m
coral('coral_red', ('#c8283a', '#ff5a5a'), '#ffc0b0'); coral('coral_pink', ('#e0559a', '#ff9ad0'), '#fff0fa')
m = Model('coral_fan', ao=.6); m.tube([(0, 0, 0), (0, .25, 0)], [.06, .045], '#8a3ac8')
for i in range(9): a = math.radians(-64 + i * 16); m.tube([(0, .2, 0), (math.sin(a) * .25, .2 + math.cos(a) * .32, .02), (math.sin(a) * .5, .2 + math.cos(a) * .72, 0)], [.035, .025, .012], ('#a04ae0', '#e0a0ff'), n=6, joint=sway(1.2)); m.ball(.03, (math.sin(a) * .5, .2 + math.cos(a) * .72, 0), '#ffe0ff', n=1, joint=sway(1.2))
[m.ring(r, .014, (0, .2, 0), '#c87af0', r=(0, 0, 32), n=14, m=5, arc=116, joint=sway(1.2)) for r in (.28, .44, .58)]
m = Model('arch', ao=.9)
for i in range(11): a = math.pi * i / 10; m.ball((.17 + .03 * (i % 3), .16, .2), (.52 * math.cos(a), .06 + .66 * math.sin(a), .03 * (i % 2)), ('#7a6a8a', '#b8a4b8'), lumps=.25, seed=i)
for i in range(6): a = math.pi * (i + .5) / 6; m.ball(.06, (.62 * math.cos(a), .12 + .78 * math.sin(a), .1), ('#ff7aa8', '#ffd24a', '#7ae0c8')[i % 3], n=1)
m = Model('anemone', ao=.5); m.cyl(.2, .2, (0, 0, 0), '#c84a8a', top=.24, n=14); [m.tube([(.15 * math.cos(a) * q, .18, .15 * math.sin(a) * q), (.24 * math.cos(a) * q, .42, .24 * math.sin(a) * q), (.3 * math.cos(a) * q, .56, .3 * math.sin(a) * q)], [.03, .028, .034], ('#ff8ac0', '#fff0a8'), n=6, joint=sway(6)) for q in (.4, 1) for a in [i * .7 for i in range(9)]]
m = Model('chest'); m.box((.7, .32, .46), (0, 0, 0), '#9a5f34', bevel=.04); [m.box((.06, .34, .5), (x, 0, 0), '#ffc62e', bevel=.01, mat=METAL) for x in (-.24, .24)]; m.cyl(.23, .7, (-.35, .5, -.28), '#b9743e', n=16, r=(0, 0, -90)); m.ball((.3, .1, .18), (0, .33, .02), '#ffd24a', mat=METAL, lumps=.2); [m.ball(.045, (.2 * math.cos(i * 2.4), .4, .12 * math.sin(i * 2.4)), ('#ff5a7a', '#5ad0ff', '#8aff9a')[i % 3], mat=SHINY, n=1) for i in range(6)]
m = Model('castle', ao=.9); m.box((.7, .5, .5), (0, 0, 0), '#c8a0d8', bevel=.04); m.box((.2, .3, .1), (0, 0, .24), '#4a3460', bevel=.03)
for x in (-.4, .4): m.cyl(.17, .8, (x, 0, .05), '#d8b4e8', n=14); m.cyl(.23, .36, (x, .8, .05), '#ff7aa8', top=.01, n=14); m.ball((.05, .08, .03), (x, .6, .21), '#ffe08a', mat=WINDOW)
for x in (-.2, 0, .2): m.box((.12, .12, .5), (x, .48, 0), '#d8b4e8', bevel=.02)
m = Model('pebble'); m.ball((.12, .07, .1), (0, .03, 0), '#ffffff')
m = Model('shell'); [m.ball((.045, .03, .16), (.14 * math.sin(a), .05, .14 * math.cos(a)), ('#ffb0c0', '#fff0e8'), r=(-16, math.degrees(a), 0)) for a in [math.radians(-60 + i * 20) for i in range(7)]]; m.ball((.07, .05, .05), (0, .04, 0), '#ff9ab0')
m = Model('bubble', ground=False, ao=0); m.ball(.1, (0, 0, 0), '#bfeeff', mat=SHINY); m.ball(.03, (.04, .05, .07), '#ffffff', mat=GLOW, n=1)
m = Model('flake', ground=False, ao=0); m.ball((.12, .035, .1), (0, 0, 0), '#e8622a', lumps=.3, n=1); m.ball((.05, .03, .05), (.02, .02, 0), '#ffb04a', n=1)
m = Model('slime', ground=False, ao=.2); [m.ball((.2 - .03 * (i % 3), .18 - .02 * i, .05), (.17 * math.cos(i * 1.9), .16 * math.sin(i * 2.3), 0), ('#4a7a1e', '#8fb83a'), lumps=.25, seed=i) for i in range(6)]
m = Model('heart', ground=False, ao=0); [m.ball((.17, .17, .1), (.12 * k, .08, 0), '#ff5a7a', mat=SHINY) for k in (-1, 1)]; m.poly([(-.27, .04), (-.2, -.1), (0, -.3), (.2, -.1), (.27, .04), (0, .1)], .14, (0, 0, 0), '#ff5a7a', bevel=.04, mat=SHINY)
# ---- the house round the tank ----
m = Model('stand'); m.box((1, 1, 1), (0, -1, 0), WOOD, bevel=.03); [m.box((.3, .7, .02), (x, -.86, .5), PALE, bevel=.02) for x in (-.32, 0, .32)]; [m.ball((.012, .03, .02), (x + .1, -.5, .52), STEEL, mat=METAL, n=1) for x in (-.32, 0, .32)]
m = Model('post', ground=False, ao=0); m.box((1, 1, 1), (0, 0, 0), '#ffffff', bevel=0)
m = Model('wall'); m.box((2, 4, .16), (0, 0, 0), '#ffffff', bevel=0); m.box((2, .24, .24), (0, 0, 0), '#e8d8c4', bevel=.02); m.box((2, .16, .22), (0, 3.9, 0), '#e8d8c4', bevel=.02)
m = Model('poster'); m.box((1.3, 1.0, .08), (0, 0, 0), CREAM, bevel=.03); m.box((1.14, .84, .1), (0, .08, 0), ('#3f9fd8', '#a8e4f6'), bevel=.01); m.ball((.3, .16, .05), (0, .5, .05), '#ff8a1e'); m.poly([(-.26, 0), (-.46, .14), (-.46, -.14)], .05, (0, .5, .05), '#ff8a1e')
m = Model('pot'); m.cyl(.2, .34, (0, 0, 0), '#e07a4a', top=.26, n=14); [m.tube([(0, .3, 0), (.2 * math.cos(a), .7, .2 * math.sin(a)), (.42 * math.cos(a), .8, .42 * math.sin(a))], [.03, .07, .01], G, n=5, joint=sway(1)) for a in [i * .9 for i in range(7)]]
m = Model('bench'); m.box((1.5, .12, .44), (0, .42, 0), PALE, bevel=.03); [m.box((.1, .42, .36), (x, 0, 0), '#4a5a7a', bevel=.02) for x in (-.55, .55)]
def balloon(m): m.tube([(.42, .5, .17), (.5, 1.5, .1)], .008, '#ffffff', joint=HAND); m.ball((.2, .25, .2), (.5, 1.75, .1), '#ff5a7a', mat=SHINY, joint=HAND)
def ice(m): m.cyl(.03, .2, (.42, .52, .22), '#e2a860', top=.08, n=10, joint=HAND); m.ball(.1, (.42, .78, .22), '#ff9ac0', joint=HAND)
def net(m): m.cyl(.025, 1.1, (.42, .3, .2), WOOD, n=8, joint=HAND); m.ring(.18, .02, (.42, 1.55, .2), STEEL, joint=HAND); m.ball((.16, .16, .05), (.42, 1.53, .15), '#d0f0ff', joint=HAND)
human('visitor1', '#e8b48a', '#5a3018', '#e8584a', '#3f5570', hold=balloon, tall=.8); human('visitor2', '#a8683e', '#1c1210', '#5fae5a', '#5fae5a', 'long', hold=ice, skirt=True)
human('visitor3', '#f0c8a4', '#dcdcd6', '#ffc83a', '#4a5a80', beard='#dcdcd6', wide=1.1); human('visitor4', '#8a5432', '#1c1210', '#f4f0e6', '#3f4560', 'curly'); human('keeper', '#c98a5a', '#2a1a14', '#2a8fb0', '#2b4a66', 'tail', hat='cap', hatc='#ffffff', hold=net)
m = Model('sub', ground=False, ao=.5); m.ball((.34, .34, .62), (0, 0, 0), '#ffc62e', mat=SHINY); m.cyl(.16, .26, (0, .28, 0), '#ffc62e', n=14); m.tube([(0, .5, 0), (0, .72, 0), (0, .72, .14)], .03, '#e8783a'); [m.ring(.1, .025, (.315 * k, .04, z), '#e8783a', r=(0, 90, 0), n=14, m=6) for k in (-1, 1) for z in (-.16, .18)]; [m.ball((.05, .09, .09), (.3 * k, .04, z), '#9fe8ff', mat=WINDOW) for k in (-1, 1) for z in (-.16, .18)]; m.ball((.18, .18, .1), (0, .02, .56), '#9fe8ff', mat=WINDOW); [m.ball((.2, .05, .03), (0, 0, -.68), '#e8783a', r=(0, 0, a), joint=turnz(0, 0, 7)) for a in (0, 90)]
save(HERE + '/../assets/models.bin')
