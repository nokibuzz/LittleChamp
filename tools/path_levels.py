#!/usr/bin/env python3
"""Level designs for "Put do Halanda" and a solver that proves each is solvable.

Writes assets/levels/path.json. Every level gets a "sol" (one line per walker)
found by a space-time search: walkers never stop, so the solver delays one of
them by a detour when two would otherwise meet. The same rules are coded in
scripts/path_sim.gd; tests/integration.gd replays every stored solution there.

    python3 tools/path_levels.py           # solve levels without a valid solution
    python3 tools/path_levels.py --force   # solve every level again
    python3 tools/path_levels.py --only 12 # (re)solve one level, 1-based
"""
import heapq
import itertools
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/levels/path.json"

# Must match scripts/path_sim.gd.
FIELD = (24, 136, 672, 1024)
SPEED = 230.0
BODY = 24.0
WALL_PAD = 14.0
POND_PAD = 10.0
GOAL_RADIUS = 76.0
BEE_RADIUS = 24.0
BAR_HALF_WIDTH = 12.0
STEP = 1.0 / 120.0
# Extra clearance the stored solutions keep, so a child tracing a hint line
# a little off still gets through.
SAFETY = 10.0


def boy(fx, fy, tx, ty): return ["boy", fx, fy, tx, ty]
def ball(fx, fy, tx, ty): return ["ball", fx, fy, tx, ty]
def dog(fx, fy, tx, ty): return ["dog", fx, fy, tx, ty]
def wall(x, y, w, h): return ("walls", [x, y, w, h])
def pond(x, y, r): return ("ponds", [x, y, r])
def bee(ax, ay, bx, by, period): return ("bees", [ax, ay, bx, by, period])
def spin(cx, cy, half, deg_per_s, start_deg=0): return ("spin", [cx, cy, half, deg_per_s, start_deg])
def car(x, y, w, h, dx, dy, period): return ("cars", [x, y, w, h, dx, dy, period])


def level(*items):
    out = {"pairs": []}
    for item in items:
        if isinstance(item, list):
            out["pairs"].append(item)
        else:
            out.setdefault(item[0], []).append(item[1])
    return out


# Coordinates are in the 720x1280 design frame; the field is x 24..696,
# y 136..1160. Walkers start at "from", homes are at "to".
DESIGNS = [
    # 1-6: one walker, still obstacles
    level(boy(360, 1040, 360, 370)),
    level(boy(170, 1050, 550, 380)),
    level(boy(560, 1050, 160, 370), wall(200, 660, 320, 56)),
    level(boy(140, 1060, 570, 340), wall(24, 520, 470, 50), wall(226, 800, 470, 50)),
    level(boy(360, 1070, 360, 340), pond(360, 700, 165)),
    level(boy(360, 1090, 360, 320), wall(24, 880, 500, 44), wall(196, 660, 500, 44), wall(24, 440, 500, 44)),
    # 7-10: one walker, moving obstacles
    level(boy(360, 1070, 360, 340), bee(120, 700, 600, 700, 6)),
    level(boy(360, 1070, 360, 330), spin(360, 700, 170, 70, 0), wall(24, 675, 50, 50), wall(646, 675, 50, 50)),
    level(boy(360, 1070, 360, 330), car(40, 668, 120, 64, 520, 0, 5)),
    level(boy(150, 1080, 570, 330), wall(24, 640, 276, 50), wall(420, 640, 276, 50), bee(140, 820, 580, 820, 6.4)),
    # 11-18: Aleksej and the ball
    level(boy(190, 1060, 190, 360), ball(530, 1060, 530, 360), wall(340, 320, 40, 780)),
    level(boy(140, 1060, 580, 360), ball(580, 1060, 140, 360)),
    level(boy(360, 1080, 360, 570), ball(600, 300, 140, 1060),
          wall(230, 430, 32, 290), wall(458, 430, 32, 290), wall(230, 690, 260, 32)),
    level(boy(200, 1060, 520, 330), ball(520, 1060, 200, 330), wall(24, 640, 300, 50), wall(396, 640, 300, 50)),
    level(boy(130, 1060, 590, 340), ball(590, 1060, 130, 340), pond(360, 700, 120)),
    level(boy(130, 1070, 130, 330), ball(590, 1070, 590, 330),
          wall(24, 640, 240, 50), wall(456, 640, 240, 50), bee(150, 860, 570, 860, 5)),
    level(boy(120, 1070, 600, 330), ball(600, 1070, 120, 330), spin(360, 700, 150, 60, 90)),
    level(boy(560, 1080, 160, 330), ball(560, 300, 160, 1060), car(40, 640, 120, 60, 520, 0, 4.5)),
    # 19-31: three walkers
    level(boy(140, 1070, 140, 350), ball(360, 1070, 360, 350), dog(580, 1070, 580, 350),
          wall(250, 300, 30, 760), wall(440, 300, 30, 760)),
    level(boy(140, 1070, 580, 340), ball(360, 1070, 360, 340), dog(580, 1070, 140, 340)),
    level(boy(300, 700, 600, 1080), ball(420, 700, 110, 1080), dog(360, 560, 600, 280),
          wall(200, 500, 40, 40), wall(480, 500, 40, 40), wall(200, 880, 40, 40), wall(480, 880, 40, 40)),
    level(boy(110, 350, 600, 1040), ball(110, 700, 600, 350), dog(110, 1050, 600, 700), pond(360, 700, 110)),
    level(boy(200, 1060, 520, 360), ball(620, 600, 200, 430), dog(120, 760, 520, 860),
          wall(100, 330, 30, 200), wall(270, 330, 30, 200), wall(100, 300, 200, 30),
          wall(420, 760, 30, 200), wall(590, 760, 30, 200), wall(420, 960, 200, 30)),
    level(boy(150, 1080, 570, 330), ball(360, 1080, 150, 330), dog(570, 1080, 360, 330),
          wall(24, 620, 290, 50), wall(406, 620, 290, 50)),
    level(boy(120, 1080, 600, 330), ball(600, 1080, 120, 330), dog(360, 1100, 360, 320),
          pond(220, 520, 90), pond(500, 520, 90), pond(360, 820, 100)),
    level(boy(360, 1080, 360, 320), ball(110, 500, 610, 900), dog(610, 500, 110, 900), pond(360, 700, 150)),
    level(boy(140, 1080, 580, 330), ball(360, 1080, 360, 330), dog(580, 1080, 140, 330),
          bee(120, 560, 600, 560, 4), bee(600, 840, 120, 840, 4)),
    level(boy(110, 1080, 610, 330), ball(610, 1080, 110, 330), dog(360, 1100, 360, 300), spin(360, 700, 190, 50, 0)),
    level(boy(360, 1090, 360, 330), ball(120, 1090, 600, 330), dog(600, 1090, 120, 330),
          car(40, 520, 110, 60, 540, 0, 4), car(570, 840, 110, 60, -530, 0, 5)),
    level(boy(140, 1060, 140, 290), ball(580, 1060, 580, 280), dog(150, 780, 150, 540),
          wall(24, 880, 440, 40), wall(256, 640, 440, 40), wall(24, 400, 440, 40)),
    level(boy(110, 1080, 600, 320), ball(600, 1080, 110, 320), dog(360, 1090, 360, 560),
          wall(250, 600, 220, 36), pond(160, 760, 70), pond(560, 760, 70), bee(140, 450, 580, 450, 5)),
    # 32-50: everything together
    level(boy(120, 1080, 600, 320), ball(600, 1080, 120, 320), spin(220, 560, 120, 80, 0), spin(500, 820, 120, -80, 0)),
    level(boy(90, 1060, 630, 330), ball(630, 1060, 90, 330),
          bee(200, 260, 200, 1040, 5), bee(360, 1040, 360, 260, 4), bee(520, 260, 520, 1040, 6)),
    level(boy(150, 1080, 560, 320), ball(150, 300, 560, 1060),
          wall(24, 560, 271, 40), wall(365, 560, 331, 40), wall(24, 840, 271, 40), wall(365, 840, 331, 40),
          wall(255, 560, 40, 320), wall(365, 560, 40, 320)),
    level(boy(600, 1090, 370, 650), ball(100, 300, 620, 1000), dog(620, 300, 110, 1080),
          wall(200, 470, 320, 30), wall(490, 470, 30, 330), wall(300, 770, 220, 30), wall(200, 470, 30, 220)),
    level(boy(80, 300, 640, 1000), ball(80, 1000, 640, 300), dog(80, 650, 640, 650),
          car(170, 160, 60, 110, 0, 860, 5), car(490, 1030, 60, 110, 0, -860, 4)),
    level(boy(360, 1100, 360, 270), ball(80, 640, 630, 640), dog(640, 1080, 100, 260),
          pond(180, 400, 80), pond(540, 400, 80), pond(360, 640, 90), pond(180, 880, 80), pond(540, 880, 80)),
    level(boy(150, 1080, 570, 320), ball(570, 1080, 150, 320), dog(360, 1100, 360, 280),
          wall(24, 500, 250, 40), wall(446, 500, 250, 40), wall(24, 800, 250, 40), wall(446, 800, 250, 40),
          bee(300, 520, 420, 520, 2.5), bee(420, 820, 300, 820, 3)),
    level(boy(150, 1080, 570, 320), ball(570, 1080, 150, 320),
          wall(24, 680, 250, 44), wall(446, 680, 250, 44), spin(360, 702, 72, 90, 0)),
    level(boy(600, 1080, 170, 380), ball(120, 620, 550, 580), dog(600, 300, 190, 920),
          wall(80, 260, 24, 200), wall(236, 260, 24, 200), wall(80, 460, 180, 24),
          wall(460, 480, 24, 160), wall(616, 480, 24, 160), wall(460, 480, 180, 24),
          wall(100, 800, 200, 24), wall(100, 1000, 200, 24), wall(100, 800, 24, 224)),
    level(boy(120, 1080, 600, 320), ball(600, 1080, 120, 320), car(40, 620, 120, 60, 520, 0, 4), bee(360, 220, 360, 1060, 5)),
    level(boy(150, 1080, 570, 1060), ball(570, 760, 150, 740), dog(150, 440, 570, 440), wall(340, 300, 40, 860)),
    level(boy(360, 1100, 360, 270), ball(120, 1100, 600, 270), dog(600, 1100, 120, 270),
          bee(100, 380, 620, 380, 3), bee(620, 640, 100, 640, 4), bee(100, 900, 620, 900, 5)),
    level(boy(360, 1100, 360, 250), ball(120, 1100, 600, 270), dog(600, 1100, 120, 270),
          car(40, 560, 120, 60, 520, 0, 3.5), pond(200, 850, 80), pond(520, 850, 80), pond(360, 400, 60)),
    level(boy(150, 1080, 570, 320), ball(570, 1080, 150, 320), dog(360, 1100, 360, 290),
          wall(24, 680, 250, 44), wall(446, 680, 250, 44), spin(360, 702, 72, 90, 0)),
    level(boy(120, 1080, 600, 260), ball(600, 880, 600, 480), dog(130, 480, 110, 890),
          wall(24, 960, 520, 36), wall(176, 760, 520, 36), wall(24, 560, 520, 36), wall(176, 360, 520, 36)),
    level(boy(360, 1090, 360, 280), ball(120, 1090, 600, 280), dog(600, 1090, 120, 280),
          spin(190, 700, 110, -90, 0), spin(530, 700, 110, 90, 0), wall(330, 640, 60, 120)),
    level(boy(150, 1090, 570, 280), ball(570, 1090, 150, 280), dog(360, 1100, 360, 250),
          wall(24, 420, 260, 40), wall(436, 420, 260, 40), spin(360, 440, 64, 100, 0),
          bee(120, 620, 600, 620, 4), car(40, 800, 120, 60, 520, 0, 4.5)),
    level(boy(100, 350, 620, 960), ball(620, 350, 100, 1000), dog(100, 650, 620, 650),
          wall(340, 136, 40, 330), wall(340, 560, 40, 200), wall(340, 860, 40, 300)),
    level(boy(360, 1100, 360, 370), ball(110, 1100, 600, 300), dog(600, 1100, 110, 300),
          wall(250, 260, 24, 200), wall(446, 260, 24, 200), wall(250, 460, 220, 24),
          spin(170, 700, 100, 80, 0), spin(550, 700, 100, -80, 0), bee(260, 860, 460, 860, 2.5),
          car(40, 960, 110, 56, 540, 0, 4)),
]


def parse(raw):
    lvl = {"pairs": [], "walls": [], "ponds": [], "bees": [], "spin": [], "cars": []}
    lvl["pairs"] = [{"kind": p[0], "from": (p[1], p[2]), "to": (p[3], p[4])} for p in raw["pairs"]]
    lvl["walls"] = [tuple(w) for w in raw.get("walls", [])]
    lvl["ponds"] = [((p[0], p[1]), p[2]) for p in raw.get("ponds", [])]
    lvl["bees"] = [((b[0], b[1]), (b[2], b[3]), b[4]) for b in raw.get("bees", [])]
    lvl["spin"] = [((s[0], s[1]), s[2], math.radians(s[3]), math.radians(s[4])) for s in raw.get("spin", [])]
    lvl["cars"] = [((c[0], c[1], c[2], c[3]), (c[4], c[5]), c[6]) for c in raw.get("cars", [])]
    return lvl


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def seg_dist(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    l2 = dx * dx + dy * dy
    t = 0.0 if l2 == 0 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2))
    return dist(p, (a[0] + dx * t, a[1] + dy * t))


def rect_dist(p, r):
    qx = min(max(p[0], r[0]), r[0] + r[2])
    qy = min(max(p[1], r[1]), r[1] + r[3])
    return dist(p, (qx, qy))


def grow(r, g):
    return (r[0] - g, r[1] - g, r[2] + 2 * g, r[3] + 2 * g)


def seg_hits_rect(a, b, r):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t0, t1 = 0.0, 1.0
    for p, q in ((-dx, a[0] - r[0]), (dx, r[0] + r[2] - a[0]), (-dy, a[1] - r[1]), (dy, r[1] + r[3] - a[1])):
        if abs(p) < 1e-9:
            if q < 0:
                return False
        else:
            t = q / p
            if p < 0:
                t0 = max(t0, t)
            else:
                t1 = min(t1, t)
            if t0 > t1:
                return False
    return True


def inside_field(p, margin=12):
    x, y, w, h = FIELD
    return x + margin <= p[0] <= x + w - margin and y + margin <= p[1] <= y + h - margin


def segment_clear(lvl, a, b, extra=0.0):
    if not inside_field(a) or not inside_field(b):
        return False
    for w in lvl["walls"]:
        if seg_hits_rect(a, b, grow(w, WALL_PAD + extra)):
            return False
    for c, r in lvl["ponds"]:
        if seg_dist(c, a, b) < r + POND_PAD + extra:
            return False
    return True


def swing(t, period):
    return .5 - .5 * math.cos(math.tau * t / max(period, .01))


def obstacle_hit(lvl, p, t, margin):
    for a, b, period in lvl["bees"]:
        if dist(p, lerp(a, b, swing(t, period))) < BODY + BEE_RADIUS + margin:
            return True
    for c, half, speed, angle in lvl["spin"]:
        ang = angle + speed * t
        d = (math.cos(ang) * half, math.sin(ang) * half)
        if seg_dist(p, (c[0] - d[0], c[1] - d[1]), (c[0] + d[0], c[1] + d[1])) < BODY + BAR_HALF_WIDTH + margin:
            return True
    for r, off, period in lvl["cars"]:
        s = swing(t, period)
        if rect_dist(p, (r[0] + off[0] * s, r[1] + off[1] * s, r[2], r[3])) < BODY - 4 + margin:
            return True
    return False


class Track:
    """A walker following a polyline at constant speed, sampled per sim step."""

    def __init__(self, points):
        self.points = points
        self.cum = [0.0]
        for i in range(1, len(points)):
            self.cum.append(self.cum[-1] + dist(points[i - 1], points[i]))
        self.length = self.cum[-1]
        # Same arrival rule as PathSim: positions at ticks k>=1, gone once travelled>=length.
        self.ticks = []
        k = 1
        while True:
            s = min(k * STEP * SPEED, self.length)
            self.ticks.append(self.at(s))
            if s >= self.length:
                break
            k += 1

    def at(self, s):
        for i in range(1, len(self.points)):
            if s <= self.cum[i]:
                seg = self.cum[i] - self.cum[i - 1]
                return lerp(self.points[i - 1], self.points[i], 0 if seg == 0 else (s - self.cum[i - 1]) / seg)
        return self.points[-1]

    def position(self, k):
        """Position at tick k (1-based) or None after arrival."""
        if k - 1 < len(self.ticks) - 1:
            return self.ticks[k - 1]
        return None  # arrived at the last tick, removed from collisions


def simulate(lvl, paths, margin=0.0):
    """Mirror of PathSim: returns (ok, crash_time, crash_point, who)."""
    tracks = [Track(p) for p in paths]
    longest = max(len(t.ticks) for t in tracks)
    for k in range(1, longest + 1):
        t = k * STEP
        pos = [tr.position(k) for tr in tracks]
        for i, p in enumerate(pos):
            if p is None:
                continue
            for j in range(i + 1, len(pos)):
                if pos[j] is not None and dist(p, pos[j]) < BODY * 2 + margin:
                    return False, t, p, (i, j)
            if obstacle_hit(lvl, p, t, margin):
                return False, t, p, (i, -1)
    return True, longest * STEP, None, None


def path_valid(lvl, idx, pts, extra=0.0):
    pair = lvl["pairs"][idx]
    if dist(pts[0], pair["from"]) > 1 or dist(pts[-1], pair["to"]) > GOAL_RADIUS:
        return False
    return all(segment_clear(lvl, pts[i - 1], pts[i], extra) for i in range(1, len(pts)))


def solution_ok(lvl, paths, margin=0.0, extra=0.0):
    if not all(path_valid(lvl, i, p, extra) for i, p in enumerate(paths)):
        return False
    return simulate(lvl, paths, margin)[0]


# ---------------------------------------------------------------- solver
GRID = 24
TIME_BUCKET = 0.06
MAX_TIME = 14.0
MOVES = [(dx, dy) for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2)
         if (dx, dy) != (0, 0) and math.gcd(abs(dx), abs(dy)) == 1]


def plan_one(lvl, idx, others, extra):
    """Space-time A*: fastest line for walker idx that avoids planned walkers."""
    pair = lvl["pairs"][idx]
    start, goal = pair["from"], pair["to"]
    x0, y0, w, h = FIELD
    xs = range(x0 + 12, x0 + w - 11, GRID)
    ys = range(y0 + 12, y0 + h - 11, GRID)
    nodes = [(x, y) for y in ys for x in xs]
    col = len(xs)
    ok_node = [segment_clear(lvl, p, p, extra) for p in nodes]

    def node_at(i, j):
        if 0 <= i < col and 0 <= j < len(ys):
            n = j * col + i
            return n if ok_node[n] else None
        return None

    def safe(a, b, t_start):
        """Walk a→b starting at time t_start, checking every tick."""
        length = dist(a, b)
        k0 = int(round(t_start / STEP))
        steps = max(1, int(math.ceil(length / (SPEED * STEP))))
        for s in range(1, steps + 1):
            k = k0 + s
            p = lerp(a, b, min(1.0, s * SPEED * STEP / length)) if length else b
            t = k * STEP
            if obstacle_hit(lvl, p, t, SAFETY):
                return False
            for o in others:
                q = o.position(k)
                if q is not None and dist(p, q) < BODY * 2 + SAFETY:
                    return False
        return True

    START = -1
    pos = lambda n: start if n == START else nodes[n]
    best = {}
    heap = [(dist(start, goal) / SPEED, 0.0, START, None)]
    parents = {}
    counter = itertools.count()
    while heap:
        f, t, n, parent = heapq.heappop(heap)
        key = (n, int(t / TIME_BUCKET))
        if key in best:
            continue
        best[key] = parent
        here = pos(n)
        if t > MAX_TIME:
            continue
        # Finish: a straight, clear, safe last step into the home.
        if dist(here, goal) <= GRID * 2.6 and segment_clear(lvl, here, goal, extra) and safe(here, goal, t):
            chain = [goal]
            k = key
            while k is not None:
                chain.append(pos(k[0]))
                k = best[k]
            return list(reversed(chain))
        if n == START:
            cands = [m for m in range(len(nodes)) if ok_node[m] and dist(nodes[m], start) <= GRID * 2.3]
        else:
            i, j = n % col, n // col
            cands = [node_at(i + dx, j + dy) for dx, dy in MOVES]
        for m in cands:
            if m is None:
                continue
            nxt = nodes[m]
            if not segment_clear(lvl, here, nxt, extra):
                continue
            t2 = t + dist(here, nxt) / SPEED
            if (m, int(t2 / TIME_BUCKET)) in best:
                continue
            if not safe(here, nxt, t):
                continue
            heapq.heappush(heap, (t2 + dist(nxt, goal) / SPEED, t2, m, key))
    return None


def rdp(points, eps):
    if len(points) < 3:
        return points
    a, b = points[0], points[-1]
    idx, far = 0, -1.0
    for i in range(1, len(points) - 1):
        d = seg_dist(points[i], a, b)
        if d > far:
            idx, far = i, d
    if far <= eps:
        return [a, b]
    return rdp(points[:idx + 1], eps)[:-1] + rdp(points[idx:], eps)


def tidy(lvl, paths):
    """Round, simplify and shortcut while the whole solution stays safe."""
    paths = [[(round(x), round(y)) for x, y in p] for p in paths]

    def good(candidate):
        return solution_ok(lvl, candidate, SAFETY * .6, 2.0)

    if not good(paths):
        return paths
    for eps in (10, 6, 3):
        trial = [rdp(p, eps) for p in paths]
        if good(trial):
            paths = trial
            break
    changed = True
    while changed:
        changed = False
        for i in range(len(paths)):
            j = 1
            while j < len(paths[i]) - 1:
                trial = [list(p) for p in paths]
                del trial[i][j]
                if good(trial):
                    paths = trial
                    changed = True
                else:
                    j += 1
    return paths


def solve(lvl):
    n = len(lvl["pairs"])
    for order in itertools.permutations(range(n)):
        for extra in (2.0, 0.0):
            planned = {}
            for idx in order:
                route = plan_one(lvl, idx, [Track(planned[k]) for k in planned], extra)
                if route is None:
                    break
                planned[idx] = route
            else:
                paths = [planned[i] for i in range(n)]
                if solution_ok(lvl, paths):
                    return tidy(lvl, paths)
    return None


def straight_works(lvl):
    paths = [[p["from"], p["to"]] for p in lvl["pairs"]]
    return solution_ok(lvl, paths)


def design_key(raw):
    return json.dumps({k: v for k, v in raw.items() if k != "sol"}, sort_keys=True)


def main():
    force = "--force" in sys.argv
    only = None
    if "--only" in sys.argv:
        only = int(sys.argv[sys.argv.index("--only") + 1]) - 1
    old = json.loads(OUT.read_text()) if OUT.exists() else []
    known = {design_key(e): e.get("sol") for e in old}
    out = []
    for i, raw in enumerate(DESIGNS):
        lvl = parse(raw)
        entry = dict(raw)
        sol = known.get(design_key(raw))
        stored = [[tuple(line[k:k + 2]) for k in range(0, len(line), 2)] for line in sol] if sol else None
        if only is not None:
            redo = only == i
        else:
            redo = force or not stored or not solution_ok(lvl, stored)
        if redo:
            stored = solve(lvl)
        if stored is None:
            print(f"Level {i + 1}: NO SOLUTION", flush=True)
            entry["sol"] = []
        else:
            entry["sol"] = [[c for pt in line for c in pt] for line in stored]
            note = "straight lines also work" if straight_works(lvl) else "needs planning"
            total = max(Track(p).length for p in stored) / SPEED
            print(f"Level {i + 1}: ok, {total:.1f}s, {note}", flush=True)
        out.append(entry)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    text = "[\n" + ",\n".join("  " + json.dumps(e, separators=(",", ":")) for e in out) + "\n]\n"
    OUT.write_text(text)


if __name__ == "__main__":
    main()
