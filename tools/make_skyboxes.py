"""Draws the low-poly skyboxes into assets/skyboxes/. Needs numpy and Pillow."""
import sys
import numpy as np
from PIL import Image

SIZE, SS = 512, 2
# face: (centre, image right, image up), in Roblox world axes
FACES = {
    "Ft": ((0,0,-1), (1,0,0), (0,1,0)), "Bk": ((0,0,1), (-1,0,0), (0,1,0)),
    "Rt": ((-1,0,0), (0,0,-1), (0,1,0)), "Lf": ((1,0,0), (0,0,1), (0,1,0)),
    "Up": ((0,1,0), (0,0,-1), (1,0,0)), "Dn": ((0,-1,0), (0,0,-1), (-1,0,0)),
}
C = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], np.float32)

def direction(az, el):
    a, e = np.radians(az), np.radians(el)
    return np.array([np.cos(e)*np.sin(a), np.sin(e), -np.cos(e)*np.cos(a)])

def inside(x, y, poly):
    hit = np.zeros(x.shape, bool)
    for (x1, y1), (x2, y2) in zip(poly, poly[1:] + poly[:1]):
        if y1 != y2:
            hit ^= ((y1 > y) != (y2 > y)) & (x < (x2-x1)*(y-y1)/(y2-y1) + x1)
    return hit

def ngon(x, y, rx, ry, n=8, start=0.0, sweep=360.0):
    steps = n if sweep == 360 else n + 1
    return [(x + rx*np.cos(np.radians(start + sweep*i/n)), y + ry*np.sin(np.radians(start + sweep*i/n))) for i in range(steps)]

def kit(kind, col):
    """Shapes about one unit tall, base at the origin."""
    w, d, l = col, col*0.8, np.minimum(col*1.18, 255)
    if kind == "cloud":
        return [(ngon(-.7,0,.55,.4,7,0,180), w), (ngon(.1,0,.75,.65,8,0,180), l), (ngon(.8,0,.5,.34,6,0,180), w),
                ([(-1.25,0),(1.3,0),(.9,-.14),(-.85,-.14)], d)]
    if kind == "pine":
        out = []
        for base, half in ((0,.34), (.26,.28), (.5,.21)):
            out += [([(-half,base),(0,base+.5),(0,base)], l), ([(0,base),(0,base+.5),(half,base)], d)]
        return out
    if kind == "tree":
        return [([(-.06,0),(.06,0),(.04,.5),(-.04,.5)], C("8c5a34")), (ngon(0,.68,.38,.34,7), w), (ngon(-.1,.78,.22,.2,6), l)]
    if kind == "palm":
        out = [([(-.05,0),(.05,0),(.16,.75),(.09,.77)], C("8c5a34"))]
        for dx, dy in ((-.5,-.1), (-.35,.2), (.05,.32), (.42,.18), (.52,-.14)):
            out.append(([(.12,.76),(.12+dx*.5,.84+dy*.6),(.12+dx,.76+dy),(.12+dx*.5,.72+dy*.5)], w if dx < 0 else d))
        return out
    if kind == "cactus":
        box = lambda a, b, c, e: [(a,b),(c,b),(c,e),(a,e)]
        return [(box(-.09,0,0,.95), l), (box(0,0,.09,.95), d), (box(-.34,.35,-.09,.47), w), (box(-.34,.45,-.22,.72), l),
                (box(.09,.5,.32,.62), w), (box(.21,.6,.32,.84), d)]
    if kind == "mushroom":
        return [([(-.1,0),(.1,0),(.07,.6),(-.07,.6)], C("f4e8d0")), (ngon(0,.55,.48,.4,7,0,180), w),
                ([(-.48,.55),(.48,.55),(.3,.48),(-.3,.48)], d), (ngon(-.18,.72,.07,.06,6), C("fff6e8")), (ngon(.16,.8,.09,.07,6), C("fff6e8"))]
    if kind == "crystal":
        return [([(-.2,0),(-.24,.62),(0,1),(0,0)], l), ([(0,0),(0,1),(.24,.62),(.2,0)], d),
                ([(.14,0),(.36,.46),(.54,.5),(.4,0)], w), ([(-.45,0),(-.5,.34),(-.34,.46),(-.16,0)], d)]
    if kind == "candy":
        return [([(-.04,0),(.04,0),(.04,.6),(-.04,.6)], C("ffffff")), (ngon(0,.72,.3,.3,10), w),
                (ngon(0,.72,.2,.2,9), C("ffffff")), (ngon(0,.72,.1,.1,8), w)]
    if kind == "island":
        return [([(-1.6,0),(-.8,.3),(.1,.42),(1.0,.22),(1.6,0)], C("f6d07a"))]
    if kind == "rock":
        return [([(-.6,0),(-.3,.5),(.05,.65),(0,0)], l), ([(0,0),(.05,.65),(.45,.35),(.6,0)], d)]
    raise ValueError(kind)

def ridge(seed, n, base, amp, sharp):
    rng = np.random.default_rng(seed)
    az = (np.arange(n) + rng.uniform(-.3, .3, n)) * 360 / n
    h = base + amp*rng.uniform(.15, 1, n)*np.where(np.arange(n) % 2, 1, sharp)
    return np.append(az, az[0]+360), np.append(h, h[0])

# zenith, middle, horizon, ground; ridges far->near: (colour, points, base deg, height deg, valley ratio, snowline)
B = {
 "Meadow": dict(sky=("3f8ff0","79bdfa","d4f0ff","70cd38"), ridges=[("8fcfc4",30,3,13,.35,0),("5dbb6a",26,1,7,.6,0)],
    clouds=("ffffff",16), props=[("tree","46be46",46,5)]),
 "Beach": dict(sky=("1fa6e8","6fd6f4","ffe9c2","30c8d6"), ridges=[("48b8d0",48,.6,.8,.9,0)],
    clouds=("fffaea",13), props=[("island","46be46",5,4),("palm","3ec85a",16,10)]),
 "Forest": dict(sky=("2f8f8a","6cc4a4","d2f2cc","2c8a3e"), ridges=[("5c9c8a",34,6,13,.5,0),("2f7c60",44,3,8,.6,0)],
    clouds=("e8faec",10), props=[("pine","228c5a",110,9)]),
 "Peaks": dict(sky=("2460c8","5c9ef0","c4ecff","3e7c82"), ridges=[("7fa8d8",18,10,30,.25,26),("4e8a8e",22,4,18,.3,17),("38707a",30,1,8,.5,0)],
    clouds=("e6fcfa",9), props=[("pine","228c5a",40,4),("crystal","78f4e8",9,5)]),
 "Autumn": dict(sky=("6a6ac0","f09a78","ffdc9c","c4a036"), ridges=[("a87088",26,4,13,.4,0),("b8623c",30,1,8,.6,0)],
    clouds=("ffdcb4",15), props=[("tree","f47828",40,7),("tree","e24234",30,6)]),
 "Snowfield": dict(sky=("24346c","5a7cbc","dcebfc","deeefc"), ridges=[("8fa8d4",20,7,22,.3,15),("aac4e4",24,2,10,.4,7)],
    clouds=("dce8ff",6), props=[("pine","348276",60,6)], stars=260, aurora=("7cf5c8","a690ff")),
 "Desert": dict(sky=("4a9ce0","f4c084","ffe6b0","e4a854"), ridges=[("d8906c",16,3,12,.95,0),("cc6c48",12,0,9,.2,0),("e0a058",18,.5,4,.7,0)],
    clouds=("ffe8c0",5), props=[("cactus","40ac5c",22,7),("rock","cc6c48",18,3)]),
 "Swamp": dict(sky=("3a3458","6e6a80","b4c47c","46603a"), ridges=[("66705e",40,3,9,.6,0),("424c40",50,1,6,.7,0)],
    clouds=("9aa680",18), props=[("tree","5e7838",45,9),("mushroom","8c6ab4",18,4)], stars=60, motes=("d8ff70",90)),
 "CherryBlossom": dict(sky=("8aa0e8","d8b4ec","ffe0ea","e4a8bc"), ridges=[("b498cc",18,5,18,.3,15),("d890b0",30,1,7,.6,0)],
    clouds=("fff0f6",14), props=[("tree","ff9ec4",55,7)], motes=("ffd0e2",260)),
 "Volcano": dict(sky=("1c0c18","66242c","ff7a38","50242a"), ridges=[("5c2a34",26,4,13,.4,0),("2a1418",30,1,9,.4,0)],
    clouds=("4a2a30",22), props=[("rock","3c2228",30,4)], motes=("ffb040",320), volcanoes=((20,30),(150,22),(262,26))),
 "CrystalCaves": dict(sky=("0a0828","2c2066","6a54b0","342c66"), ridges=[("43348a",40,8,22,.15,0),("281c5c",34,2,14,.15,0)],
    props=[("crystal","78e6f0",26,11),("crystal","b08cff",24,9)], stars=500, hang=("3a2c7c",44)),
 "MushroomGrove": dict(sky=("2a1c5c","7a56b0","d8b4f0","584a80"), ridges=[("7a62a8",28,4,11,.5,0),("4c3c7c",36,1,7,.6,0)],
    clouds=("c8b0ec",8), props=[("mushroom","e0569c",18,17),("mushroom","5ec8c8",26,9)], stars=220, motes=("a8fff0",180)),
 "CandyLand": dict(sky=("7ab4ff","c4d4ff","ffd4ec","ff9ccc"), ridges=[("c8a8f0",20,5,13,.6,11),("ff8cc4",18,1,9,.7,6),("96e4c8",24,0,5,.8,0)],
    clouds=("ffffff",15), props=[("candy","ff5c9c",22,9),("candy","ffb43c",20,7)]),
}

def scene(cfg, seed):
    """Every shape as (centre az, el, size in degrees, polygons), back to front."""
    rng = np.random.default_rng(seed)
    out = []
    if "clouds" in cfg:
        col, n = cfg["clouds"]
        for i in range(n):
            out.append((i*360/n + rng.uniform(-9, 9), rng.uniform(17, 55), rng.uniform(4, 8), kit("cloud", C(col))))
    for az, h in cfg.get("volcanoes", ()):
        t = h/30
        cone = [([(-1.5,-.2),(-.25,1),(0,.94),(0,-.2)], C("4a2028")), ([(0,-.2),(0,.94),(.25,1),(1.5,-.2)], C("32141c")),
                ([(-.25,1),(0,.94),(.25,1),(0,1.06)], C("ffc040")), ([(-.14,.97),(-.02,.95),(-.2,.45),(-.1,.62)], C("ff6a20")),
                ([(.06,.95),(.16,.98),(.4,.35),(.2,.6)], C("ff8428"))]
        smoke = [(ngon(dx, dy, r, r*.8, 7), C(c)) for dx, dy, r, c in ((0,1.3,.2,"6a3438"),(.15,1.55,.27,"57292f"),(.4,1.82,.33,"46222a"))]
        out.append((az, 0, h, cone + smoke))
    return out

def props(cfg, seed):
    rng = np.random.default_rng(seed + 1)
    out = []
    for kind, col, n, size in cfg["props"]:
        for i in range(n):
            out.append((i*360/n + rng.uniform(-4, 4), rng.uniform(-3, .5), size*rng.uniform(.6, 1.15), kit(kind, C(col)*rng.uniform(.9, 1.08))))
    out.sort(key=lambda s: -s[1])
    return out

def render(name, face):
    cfg, seed = B[name], list(B).index(name)*101
    rng = np.random.default_rng(seed)
    n = SIZE*SS
    t = (np.arange(n) + .5)/n*2 - 1
    u, v = np.meshgrid(t, -t)
    c, r, up = (np.array(a, np.float64) for a in FACES[face])
    d = (c + u[..., None]*r + v[..., None]*up).reshape(-1, 3)
    d /= np.linalg.norm(d, axis=1)[:, None]
    el = np.degrees(np.arcsin(d[:, 1]))
    az = np.degrees(np.arctan2(d[:, 0], -d[:, 2])) % 360

    zen, mid, hor, gnd = (C(h) for h in cfg["sky"])
    img = np.empty((len(d), 3), np.float32)
    for i in range(3):
        img[:, i] = np.interp(el, [-90, -6, 0, 3, 28, 90], [gnd[i]*.8, gnd[i], hor[i], hor[i], mid[i], zen[i]])
    # faceted shading: nearest of a fixed set of points on the sphere
    pts = rng.normal(size=(700, 3))
    pts = (pts/np.linalg.norm(pts, axis=1)[:, None]).astype(np.float32)
    tone = rng.uniform(.955, 1.045, len(pts)).astype(np.float32)
    df = d.astype(np.float32)
    for s in range(0, len(d), 65536):
        img[s:s+65536] *= tone[np.argmax(df[s:s+65536] @ pts.T, axis=1)][:, None]

    def dots(col, count, lo, hi, size):
        for p in rng.normal(size=(count, 3)):
            p /= np.linalg.norm(p)
            if np.degrees(np.arcsin(p[1])) < lo: p[1] = -p[1]
            if not lo <= np.degrees(np.arcsin(p[1])) <= hi: continue
            img[d @ p > np.cos(np.radians(size*rng.uniform(.6, 1.6)))] = col

    if "stars" in cfg: dots(C("fff8ff"), cfg["stars"], 12, 90, .22)
    if "aurora" in cfg:
        for k, col in enumerate(cfg["aurora"]):
            knots = np.arange(0, 361, 15)
            wave = rng.uniform(-6, 6, len(knots)); wave[-1] = wave[0]
            low = 24 + 13*k + np.interp(az, knots, wave)
            a = np.where((el > low) & (el < low+14), 1 - (el-low)/14, 0)*.65
            a *= .7 + .3*np.sign(np.sin(np.radians(az*30)))
            img += (C(col) - img)*np.clip(a, 0, 1)[:, None].astype(np.float32)

    def draw(shapes):
        for saz, sel, size, polys in shapes:
            sc = direction(saz, sel)
            er = np.array([np.cos(np.radians(saz)), 0, np.sin(np.radians(saz))])
            eu = np.cross(er, sc)
            if eu[1] < 0: eu = -eu
            k = np.tan(np.radians(size))
            dot = d @ sc
            idx = np.nonzero(dot > np.cos(min(np.arctan(k*2.3), 1.4)))[0]
            if not len(idx): continue
            x = (d[idx] @ er)/dot[idx]/k
            y = (d[idx] @ eu)/dot[idx]/k
            for poly, col in polys:
                img[idx[inside(x, y, poly)]] = np.minimum(col, 255)

    draw(scene(cfg, seed))
    layers = cfg["ridges"]
    for li, (col, count, base, amp, sharp, snow) in enumerate(layers):
        kaz, kh = ridge(seed + li + 5, count, base, amp, sharp)
        h = np.interp(az, kaz, kh, period=None) if kaz[0] <= 0 else np.interp(np.where(az < kaz[0], az+360, az), kaz, kh)
        a = np.where(az < kaz[0], az+360, az)
        seg = np.clip(np.searchsorted(kaz, a, side="right") - 1, 0, count-1)
        lit = np.where(np.diff(kh)[seg] > 0, 1.1, .9)
        m = (el < h) & (el > -5)
        img[m] = np.minimum(C(col)*lit[m][:, None], 255)
        if snow:
            cap = m & (el > snow + 1.6*np.sin(np.radians(az*23)))
            img[cap] = np.minimum(C("f2f8ff")*lit[cap][:, None], 255)
        if "hang" in cfg and li == 0:
            hcol, hn = cfg["hang"]
            haz, hh = ridge(seed + 50, hn, 8, 24, .1)
            drop = np.interp(np.where(az < haz[0], az+360, az), haz, hh)
            top = el > 72 - drop
            img[top] = C(hcol)*np.where(np.sin(np.radians(az[top]*hn/2 + el[top]*5)) > 0, 1.14, .9)[:, None]
    below = el < -5
    img[below] = gnd*np.clip(1 + el[below]/450, .8, 1)[:, None]*(img[below].mean(axis=1) / max(gnd.mean(), 1)).clip(.93, 1.05)[:, None]
    draw(props(cfg, seed))
    if "motes" in cfg: dots(C(cfg["motes"][0]), cfg["motes"][1], -4, 45, .25)

    out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8).reshape(n, n, 3))
    return out.resize((SIZE, SIZE), Image.LANCZOS)

if __name__ == "__main__":
    for name in sys.argv[1:] or B:
        for face in FACES:
            render(name, face).save(f"assets/skyboxes/{name}_{face}.png", optimize=True)
