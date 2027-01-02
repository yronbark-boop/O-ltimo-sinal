"""Gera Erick e Helena a partir da base e dos alvos do MakeHuman (CC0).
Uso: python3 -I tools/build_characters.py   (requer numpy)
Saída: assets/models/{erick,helena}.json. Frente = -Z, metros, pés em y=0."""
import json, os
import numpy as np

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "makehuman")

base, faces, group = [], {}, None
for line in open(os.path.join(SRC, "base.obj")):
    p = line.split()
    if not p:
        continue
    if p[0] == "v":
        base.append([float(x) for x in p[1:4]])
    elif p[0] == "g":
        group = p[1]
    elif p[0] == "f":
        idx = [int(x.split("/")[0]) - 1 for x in p[1:]]
        for i in range(1, len(idx) - 1):
            faces.setdefault(group, []).append([idx[0], idx[i], idx[i + 1]])
base = np.array(base)
faces = {k: np.array(v) for k, v in faces.items()}
skel = json.load(open(os.path.join(SRC, "default.mhskel")))
weights = json.load(open(os.path.join(SRC, "default_weights.mhw")))["weights"]

def target(name):
    d = np.zeros_like(base)
    for line in open(os.path.join(SRC, "targets", name + ".target")):
        p = line.split()
        if len(p) == 4 and not line.startswith("#"):
            d[int(p[0])] = [float(x) for x in p[1:]]
    return d

BONES = [("hips", -1, "spine05"), ("spine", 0, "spine03"), ("chest", 1, "spine02"),
         ("neck", 2, "neck01"), ("head", 3, "head")]
for s in "LR":
    b = len(BONES)
    BONES += [(f"upperarm_{s}", 2, f"upperarm01.{s}"), (f"forearm_{s}", b, f"lowerarm01.{s}"),
              (f"thigh_{s}", 0, f"upperleg01.{s}"), (f"shin_{s}", b + 2, f"lowerleg01.{s}"),
              (f"foot_{s}", b + 3, f"foot.{s}")]
NAMES = [b[0] for b in BONES]
B = NAMES.index
DIRECT = {"root": "hips", "spine05": "hips", "spine04": "spine", "spine03": "spine",
          "spine02": "chest", "spine01": "chest", "neck01": "neck", "head": "head"}
for s in "LR":
    DIRECT.update({f"pelvis.{s}": "hips", f"clavicle.{s}": "chest", f"shoulder01.{s}": "chest",
                   f"breast.{s}": "chest", f"upperarm01.{s}": f"upperarm_{s}",
                   f"lowerarm01.{s}": f"forearm_{s}", f"upperleg01.{s}": f"thigh_{s}",
                   f"lowerleg01.{s}": f"shin_{s}", f"foot.{s}": f"foot_{s}"})

def game_bone(name):
    while name not in DIRECT:
        name = skel["bones"][name]["parent"]
    return B(DIRECT[name])

W0 = np.zeros((len(base), len(BONES)))
HAND = np.zeros(len(base))
for bone, lst in weights.items():
    if bone in skel["bones"]:
        gb = game_bone(bone)
        hand = bone.startswith(("wrist", "finger", "metacarpal"))
        for vi, w in lst:
            W0[vi, gb] += w
            HAND[vi] += w if hand else 0.0

def norm(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)

def normals(P, T):
    n = np.zeros_like(P)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    for i in range(3):
        np.add.at(n, T[:, i], fn)
    return norm(n)

def rot_between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)

def smooth(P, T, sel, rounds, amount=0.6):
    nb = {}
    for a, b, c in T:
        nb.setdefault(a, set()).update((b, c)); nb.setdefault(b, set()).update((a, c)); nb.setdefault(c, set()).update((a, b))
    for _ in range(rounds):
        new = P.copy()
        for i in sel:
            if i in nb:
                new[i] = P[i] * (1 - amount) + P[list(nb[i])].mean(axis=0) * amount
        P = new
    return P

class Person:
    def __init__(self, sex, height):
        V = base + target(f"universal-{sex}-young-averagemuscle-averageweight") + target(f"caucasian-{sex}-young")
        shapes = {
            "blink": target("eye-left-closure") + target("eye-right-closure"),
            "mouth": target("mouth-open"),
            "sad": target("eyebrows-left-inner-up") + target("eyebrows-right-inner-up"),
        }
        lips = np.linalg.norm(target("mouth-eversion"), axis=1)
        self.lips = np.clip((lips - lips.max() * 0.22) / (lips.max() * 0.2), 0, 1)
        J = np.array([V[skel["joints"][skel["bones"][b[2]]["head"]]].mean(axis=0) for b in BONES])
        body = np.unique(faces["body"])
        floor, top = V[body, 1].min(), V[body, 1].max()
        k = height / (top - floor)
        flip = np.array([-1.0, 1.0, -1.0])
        V0 = V
        J_raw_offset = np.array([0, floor, 0]) * flip * k
        V = (V - [0, floor, 0]) * k * flip
        J = (J - [0, floor, 0]) * k * flip
        shapes = {n: d * k * flip for n, d in shapes.items()}
        W = W0 / np.maximum(W0.sum(axis=1, keepdims=True), 1e-9)
        for g in faces:
            if g.startswith(("helper-l-eye", "helper-r-eye", "helper-upper", "helper-lower", "helper-tongue")):
                i = np.unique(faces[g]); W[i] = 0; W[i, B("head")] = 1
        # braços junto ao corpo
        J_u0 = {s: J[B(f"upperarm_{s}")].copy() for s in "LR"}
        for s in "LR":
            u, f = B(f"upperarm_{s}"), B(f"forearm_{s}")
            R = rot_between(J[f] - J[u], np.array([np.sign(J[u, 0]) * 0.13, -1.0, 0.0]))
            w = (W[:, u] + W[:, f])[:, None]
            V = V * (1 - w) + ((V - J[u]) @ R.T + J[u]) * w
            J[f] = (J[f] - J[u]) @ R.T + J[u]
            # antebraço quase reto: sem isso as mãos ficam projetadas para a frente
            wrist = V0[skel["joints"][skel["bones"][f"wrist.{s}"]["head"]]].mean(axis=0) * flip * k - J_raw_offset
            wrist = (wrist - J_u0[s]) @ R.T + J_u0[s]
            R2 = rot_between(wrist - J[f], np.array([np.sign(J[u, 0]) * 0.06, -1.0, -0.08]))
            w = W[:, f][:, None]
            V = V * (1 - w) + ((V - J[f]) @ R2.T + J[f]) * w
        for s in "LR":
            t, sh, ft = (B(f"{n}_{s}") for n in ("thigh", "shin", "foot"))
            R = rot_between(J[ft] - J[t], np.array([np.sign(J[t, 0]) * 0.03, -1.0, 0.0]))
            w = W[:, [t, sh, ft]].sum(axis=1)[:, None]
            V = V * (1 - w) + ((V - J[t]) @ R.T + J[t]) * w
            for j in (sh, ft):
                J[j] = (J[j] - J[t]) @ R.T + J[t]
        drop = V[body, 1].min()
        V[:, 1] -= drop; J[:, 1] -= drop
        self.V, self.J, self.W, self.shapes = V, J, W, shapes
        self.N = normals(V, np.vstack([faces[g] for g in faces if not g.startswith("joint")]))
        dom = W.argmax(axis=1)
        self.arm = np.isin(dom, [B(n) for n in NAMES if "arm" in n])
        eyes = np.unique(faces["helper-l-eye"])
        c = V[eyes].mean(axis=0)
        self.eye = np.array([abs(c[0]), c[1], c[2]])
        self.surfaces = []

    def surface(self, name, tris, offset=0.0, color=None, morph=True, P=None):
        """Acrescenta uma superfície a partir de triângulos do corpo base."""
        P = self.V if P is None else P
        used = np.unique(tris)
        remap = -np.ones(len(P), int); remap[used] = np.arange(len(used))
        T = remap[tris]
        nrm = self.N[used]
        pos = P[used] + nrm * offset
        self.add(name, pos, nrm, T, self.W[used], rest=pos, color=None if color is None else color[used],
                 shapes={n: d[used] for n, d in self.shapes.items()} if morph else None)

    def add(self, name, pos, nrm, T, W, rest=None, color=None, shapes=None, uv=None):
        bones = np.argsort(-W, axis=1)[:, :4]
        wts = np.take_along_axis(W, bones, axis=1)
        wts /= wts.sum(axis=1, keepdims=True)
        s = {"name": name, "verts": np.round(pos, 4).ravel().tolist(), "normals": np.round(nrm, 3).ravel().tolist(),
             "bones": bones.ravel().tolist(), "weights": np.round(wts, 3).ravel().tolist(),
             "indices": np.asarray(T)[:, ::-1].ravel().tolist()}
        if color is not None:
            s["colors"] = np.round(color, 3).ravel().tolist()
        if uv is not None:
            s["uv"] = np.round(uv, 3).ravel().tolist()
        if shapes:
            s["shapes"] = {n: np.round(d, 4).ravel().tolist() for n, d in shapes.items()}
        self.surfaces.append(s)

    def bone_weights(self, count, bone):
        W = np.zeros((count, len(BONES))); W[:, B(bone)] = 1
        return W

    def skin_colors(self, tone, stubble, lip):
        V, (ex, ey, ez) = self.V, self.eye
        c = np.tile(np.array(tone), (len(V), 1))
        def blob(center, radius):
            return np.clip(1 - np.linalg.norm(V - center, axis=1) / radius, 0, 1)[:, None]
        for sx in (-ex, ex):
            c = c * (1 - blob([sx, ey - 0.014, ez - 0.01], 0.024) * np.array([0.22, 0.30, 0.22]))   # olheira
            c = c + blob([sx * 1.7, ey - 0.045, ez + 0.005], 0.045) * np.array([0.04, -0.005, -0.01])  # face
        c = c + blob([0, ey - 0.04, ez - 0.035], 0.022) * np.array([0.045, -0.005, -0.012])           # nariz
        jaw = np.clip((ey - 0.055 - V[:, 1]) / 0.02, 0, 1) * (V[:, 2] < ez + 0.06) * (V[:, 1] > ey - 0.135)
        c = c * (1 - jaw[:, None] * stubble * np.array([0.9, 0.85, 0.75]))
        front = (V[:, 2] < ez + 0.02)
        l = (self.lips * front)[:, None]
        return c * (1 - l) + np.array(lip) * l

    def head_surfaces(self, tone, stubble, lip, neck_cut):
        V, T = self.V, faces["body"]
        cen = V[T].mean(axis=1)
        hand = HAND[T].mean(axis=1) > 0.35
        head = cen[:, 1] > neck_cut - 0.035
        colors = self.skin_colors(tone, stubble, lip)
        self.surface("skin", T[head | hand], color=colors)
        self.surface("eyes", np.vstack([faces["helper-l-eye"], faces["helper-r-eye"]]), morph=False)
        self.surface("teeth", np.vstack([faces["helper-upper-teeth"], faces["helper-lower-teeth"]]))
        self.surface("mouth", faces["helper-tongue"])
        self.surface("lashes", np.vstack([faces["helper-l-eyelashes-2"], faces["helper-r-eyelashes-2"]]))
        return head, hand

    def brows(self, color, thickness):
        """Sobrancelhas em fita, assentadas sobre a testa."""
        V = self.V
        ex, ey, ez = self.eye
        head = np.unique(faces["body"])
        head = head[(V[head, 1] > ey) & (V[head, 2] < ez + 0.03)]
        for side in (-1, 1):
            pts = []
            for i in range(9):
                t = i / 8
                x = side * (0.010 + 0.043 * t)
                y = ey + 0.019 + 0.007 * np.sin(np.pi * min(t * 0.75 + 0.1, 1)) - 0.004 * t
                for dy in (thickness * (1 - 0.6 * t), -thickness * (1 - 0.6 * t)):
                    d = (V[head, 0] - x) ** 2 + (V[head, 1] - y - dy) ** 2
                    near = head[np.argsort(d)[:4]]
                    wt = 1 / (np.sqrt((V[near, 0] - x) ** 2 + (V[near, 1] - y - dy) ** 2) + 0.002)
                    z = (V[near, 2] * wt).sum() / wt.sum()
                    pts.append(([x, y + dy, z - 0.0022], near[0]))
            pos = np.array([p for p, _ in pts])
            T = []
            for i in range(8):
                a = i * 2
                quad = [[a, a + 1, a + 2], [a + 2, a + 1, a + 3]]
                T += quad if side > 0 else [q[::-1] for q in quad]
            nrm = np.tile([0, 0, -1.0], (len(pos), 1))
            self.add("brows", pos, nrm, np.array(T), self.bone_weights(len(pos), "head"), rest=pos,
                     color=np.tile(color, (len(pos), 1)),
                     shapes={"blink": np.zeros_like(pos), "mouth": np.zeros_like(pos),
                             "sad": np.array([self.shapes["sad"][n] for _, n in pts])})

    def scalp(self):
        V, T = self.V, faces["body"]
        ex, ey, ez = self.eye
        c = V[T].mean(axis=1)
        x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]
        top = y > ey + 0.062 + np.clip((ez + 0.04 - z), 0, 1) * 0.1
        side = (z > ez + 0.055) & (y > ey + 0.015)
        back = (z > ez + 0.115) & (y > ey - 0.065)
        ear = (x > 0.062) & (y < ey + 0.032) & (z < ez + 0.125)
        return T[(top | side | back) & ~ear & (y > ey - 0.07)]

    def hair(self, color, strands, length, width, seed, long_hair=False):
        """Mechas em fitas que caem a partir do couro cabeludo, sem entrar no rosto."""
        rng = np.random.default_rng(seed)
        V, N = self.V, self.N
        ex, ey, ez = self.eye
        sc = self.scalp()
        self.surface("scalp", sc, offset=0.0035, morph=False)
        area = np.linalg.norm(np.cross(V[sc[:, 1]] - V[sc[:, 0]], V[sc[:, 2]] - V[sc[:, 0]]), axis=1)
        pick = rng.choice(len(sc), strands, p=area / area.sum())
        head_ids = np.unique(sc)
        lo, hi = V[head_ids].min(axis=0), V[head_ids].max(axis=0)
        center = np.array([0, ey + 0.015, (lo[2] + hi[2]) / 2])
        radius = np.array([hi[0] + 0.006, hi[1] - center[1] + 0.006, (hi[2] - lo[2]) / 2 + 0.006])
        pos, nrm, uv, T = [], [], [], []
        SEG = 6
        for s in pick:
            w = rng.dirichlet([1, 1, 1])
            root = w @ V[sc[s]]
            n = norm(w @ N[sc[s]])
            front = root[2] < center[2] - 0.02
            side = np.sign(root[0] + 0.012) or 1.0
            if front:
                flow = np.array([side * rng.uniform(0.7, 1.1), rng.uniform(-0.15, 0.2), rng.uniform(0.25, 0.6)])
            else:
                flow = np.array([root[0] * 3 + rng.uniform(-0.25, 0.25), -0.8, rng.uniform(-0.1, 0.35)])
            L = rng.uniform(*length)
            p, d = root + n * 0.004, norm(n * 0.18 + norm(flow) * 0.82)
            path = [p]
            lift = rng.uniform(1.04, 1.14)
            for i in range(SEG):
                d = norm(d + np.array([0, -0.50 if long_hair else -0.42, 0]) + rng.normal(0, 0.055, 3))
                p = p + d * L / SEG
                q = (p - center) / radius
                r = np.linalg.norm(q)
                if p[1] > ey - 0.06 and (r < lift or r > lift + 0.07):   # acompanha o crânio
                    p = center + norm(q) * np.clip(r, lift, lift + 0.07) * radius
                if p[2] < ez + 0.035 and p[1] < ey + 0.04 and abs(p[0]) < 0.064:     # rosto livre
                    p[0] = side * 0.066
                if long_hair and p[1] < ey - 0.13:                                    # cai pelas costas
                    p[2] = max(p[2], center[2] + 0.085)
                path.append(p)
            path = np.array(path)
            wd = rng.uniform(*width)
            start = len(pos)
            u0 = rng.uniform(0, 8)
            for i, q in enumerate(path):
                tang = norm(path[min(i + 1, SEG)] - path[max(i - 1, 0)])
                out = norm((q - center) * np.array([1, 0.6, 1]) + n * 0.02)
                across = norm(np.cross(tang, out)) * wd * (1.0 - 0.45 * (i / SEG) ** 2)
                for k, sgn in enumerate((-0.5, 0.5)):
                    pos.append(q + across * sgn); nrm.append(out); uv.append([u0 + k, i / SEG])
            for i in range(SEG):
                a = start + i * 2
                T += [[a, a + 1, a + 2], [a + 2, a + 1, a + 3]]
        head = self.J[B("head")]
        pos = np.array(pos) - head
        self.hair_data = {"verts": np.round(pos, 4).ravel().tolist(), "normals": np.round(nrm, 3).ravel().tolist(),
                          "uv": np.round(uv, 3).ravel().tolist(), "indices": np.array(T).ravel().tolist(),
                          "color": color}

    def save(self, name):
        data = {"bones": [{"name": b[0], "parent": b[1], "pos": np.round(self.J[i], 4).tolist()} for i, b in enumerate(BONES)],
                "surfaces": self.surfaces, "hair": self.hair_data, "eye": np.round(self.eye, 4).tolist()}
        path = os.path.join(ROOT, "..", "assets", "models", name + ".json")
        json.dump(data, open(path, "w"), separators=(",", ":"))
        tris = sum(len(s["indices"]) for s in self.surfaces) // 3 + len(self.hair_data["indices"]) // 3
        print(name, "triângulos", tris, "KB", os.path.getsize(path) // 1024, "olho", np.round(self.eye, 3),
              "pescoço", np.round(self.J[B("neck")], 3))

# ---------------------------------------------------------------- Erick
def erick():
    p = Person("male", 1.80)
    V, T = p.V, faces["body"]
    cut = p.J[B("neck")][1] + 0.012
    head, hand = p.head_surfaces([0.62, 0.45, 0.36], 0.16, [0.52, 0.29, 0.27], cut)
    cen = V[T].mean(axis=1)
    leg = W0[:, [B(n) for n in NAMES if n.startswith(("thigh", "shin", "foot"))]].sum(axis=1)
    y = cen[:, 1]
    armf = p.arm[T].any(axis=1)
    top = (y <= cut) & ~hand & (armf | (y > 0.93))
    pants = ~hand & ~armf & (y <= 0.96) & (y > 0.095)
    # tecido: alisa o tronco e as pernas para não parecer pele
    body = np.unique(T[top | pants])
    P = smooth(p.V.copy(), T, [i for i in body if V[i, 1] > 0.55 and not p.arm[i]], 10)
    p.surface("jacket", T[top], offset=0.016, morph=False, P=P)
    p.surface("pants", T[pants], offset=0.009, morph=False, P=P)
    # sapatos: os pés inflados e alisados (dedos somem), com sola reta
    shoe = (cen[:, 1] <= 0.125) & ~armf
    ids = np.unique(T[shoe])
    S = smooth(p.V.copy(), T, [i for i in ids if V[i, 1] < 0.09], 14)
    S = S + p.N * 0.011
    # cada fatia do pé vira uma elipse: o bico fica liso, sem dedos
    for side in (-1, 1):
        foot = ids[(np.sign(V[ids, 0]) == side) & (V[ids, 1] < 0.085)]
        z = S[foot, 2]
        for i in foot:
            near = foot[np.abs(z - S[i, 2]) < 0.022]
            lo, hi = S[near].min(axis=0), S[near].max(axis=0)
            c, r = (lo + hi) / 2, np.maximum((hi - lo) / 2, [0.030, 0.022, 1])
            d = (S[i, :2] - c[:2]) / r[:2]
            S[i, :2] = c[:2] + d / max(np.linalg.norm(d), 0.2) * r[:2]
    S[:, 1] = np.maximum(S[:, 1], 0.002)
    p.surface("shoes", T[shoe], morph=False, P=S)
    collar(p, cut)
    p.brows([0.13, 0.08, 0.06], 0.0030)
    p.hair([0.032, 0.022, 0.017], 620, (0.085, 0.165), (0.012, 0.022), 41)
    p.save("erick")

def collar(p, cut):
    """Gola da jaqueta: aro aberto na frente, seguindo o contorno do pescoço."""
    V = p.V
    ids = np.unique(faces["body"])
    ring = ids[(np.abs(V[ids, 1] - cut) < 0.012) & ~p.arm[ids] & (np.abs(V[ids, 0]) < 0.11)]
    c = np.array([0, cut, (V[ring, 2].min() + V[ring, 2].max()) / 2])
    pos, nrm, T = [], [], []
    N = 36
    gap = 0.42
    for i in range(N + 1):
        a = -np.pi + gap + (2 * np.pi - 2 * gap) * i / N      # ângulo 0 = nuca, ±pi = frente
        d = np.array([np.sin(a), 0, np.cos(a)])
        dirs = V[ring] - c; dirs[:, 1] = 0
        score = norm(dirs) @ d
        near = ring[score > max(np.sort(score)[-6], 0.9)]
        r = np.linalg.norm((V[near] - c)[:, [0, 2]], axis=1).max()
        front = (1 - np.cos(a)) / 2
        for j, (dr, dy) in enumerate([(0.020, -0.030), (0.013, 0.012 - 0.018 * front), (0.016, 0.026 - 0.030 * front), (0.040, -0.004 - 0.030 * front)]):
            pos.append(c + d * (r + dr) + [0, dy, 0]); nrm.append(norm(d + [0, 0.4, 0]))
    for i in range(N):
        for j in range(3):
            a = i * 4 + j
            T += [[a, a + 4, a + 1], [a + 1, a + 4, a + 5]]
    W = np.zeros((len(pos), len(BONES))); W[:, B("chest")] = 0.65; W[:, B("neck")] = 0.35
    p.add("collar", np.array(pos), np.array(nrm), np.array(T), W)

# ---------------------------------------------------------------- Helena (aparência provisória)
def helena():
    p = Person("female", 1.68)
    V, T = p.V, faces["body"]
    cut = p.J[B("neck")][1] - 0.025
    cen = V[T].mean(axis=1)
    colors = p.skin_colors([0.70, 0.55, 0.48], 0.0, [0.60, 0.28, 0.29])
    waist = p.J[B("spine")][1] - 0.05
    armf = p.arm[T].any(axis=1)
    dress = ~armf & (cen[:, 1] < cut - 0.065) & (cen[:, 1] > waist - 0.02)
    # pele: cabeça, braços e pernas abaixo da saia
    skin = (cen[:, 1] >= cut - 0.075) | armf | (cen[:, 1] < 0.50)
    p.surface("skin", T[skin], color=colors)
    p.surface("eyes", np.vstack([faces["helper-l-eye"], faces["helper-r-eye"]]), morph=False)
    p.surface("teeth", np.vstack([faces["helper-upper-teeth"], faces["helper-lower-teeth"]]))
    p.surface("mouth", faces["helper-tongue"])
    p.surface("lashes", np.vstack([faces["helper-l-eyelashes-2"], faces["helper-r-eyelashes-2"]]))
    P = smooth(p.V.copy(), T, np.unique(T[dress]), 8)
    p.surface("dress", T[dress], offset=0.007, morph=False, P=P)
    # saia: a peça auxiliar da base, afinada e alongada
    sk = faces["helper-skirt"]
    ids = np.unique(sk)
    S = p.V.copy()
    hi, lo = S[ids, 1].max(), S[ids, 1].min()
    t = (hi - S[ids, 1]) / (hi - lo)
    S[ids, 1] = waist + 0.04 - t * (waist - 0.36)
    ang = np.arctan2(S[ids, 0], S[ids, 2])
    S[ids, 0] *= 1.16 + t * 0.16 + 0.05 * t * np.sin(ang * 11)
    S[ids, 2] *= 1.28 + t * 0.24 + 0.05 * t * np.sin(ang * 11)
    p.W[ids] = 0
    p.W[ids, B("hips")] = 1
    p.surface("skirt", sk, offset=0.006, morph=False, P=S)
    p.brows([0.17, 0.10, 0.07], 0.0021)
    p.hair([0.060, 0.032, 0.020], 700, (0.30, 0.46), (0.014, 0.024), 12, long_hair=True)
    p.save("helena")

erick()
helena()
