"""Converte o corpo humano base do MakeHuman (CC0) no modelo leve do jogo.
Uso: python3 -I tools/build_player.py  (requer numpy e fast-simplification)"""
import json, os
import numpy as np
import fast_simplification

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "makehuman")

verts, faces, group = [], {}, None
for line in open(os.path.join(SRC, "base.obj")):
    p = line.split()
    if not p:
        continue
    if p[0] == "v":
        verts.append([float(x) for x in p[1:4]])
    elif p[0] == "g":
        group = p[1]
    elif p[0] == "f":
        idx = [int(x.split("/")[0]) - 1 for x in p[1:]]
        for i in range(1, len(idx) - 1):
            faces.setdefault(group, []).append([idx[0], idx[i], idx[i + 1]])
V = np.array(verts)
skel = json.load(open(os.path.join(SRC, "default.mhskel")))
weights = json.load(open(os.path.join(SRC, "default_weights.mhw")))["weights"]

# ossos do jogo: nome, pai, (osso MakeHuman cuja cabeça é a junta)
BONES = [("hips", -1, "spine05"), ("spine", 0, "spine03"), ("chest", 1, "spine02"),
         ("neck", 2, "neck01"), ("head", 3, "head")]
for s in "LR":
    b = len(BONES)
    BONES += [(f"upperarm_{s}", 2, f"upperarm01.{s}"), (f"forearm_{s}", b, f"lowerarm01.{s}"),
              (f"thigh_{s}", 0, f"upperleg01.{s}"), (f"shin_{s}", b + 2, f"lowerleg01.{s}"),
              (f"foot_{s}", b + 3, f"foot.{s}")]
NAMES = [b[0] for b in BONES]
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
    return NAMES.index(DIRECT[name])

W = np.zeros((len(V), len(BONES)))
for bone, lst in weights.items():
    if bone in skel["bones"]:
        gb = game_bone(bone)
        for vi, w in lst:
            W[vi, gb] += w

def joint(bone):
    return V[skel["joints"][skel["bones"][bone]["head"]]].mean(axis=0)
J = np.array([joint(b[2]) for b in BONES])

body_idx = np.unique(np.array(faces["body"]))
eye_idx = np.unique(np.array(faces["helper-l-eye"] + faces["helper-r-eye"]))
# metros, pés em y=0, 1,80 m, olhando para -Z
floor, top = V[body_idx, 1].min(), V[body_idx, 1].max()
k = 1.80 / (top - floor)
def conv(a):
    b = (a - [0, floor, 0]) * k
    b[:, 0] *= -1
    b[:, 2] *= -1
    return b
V, J = conv(V), conv(J)
W[eye_idx] = 0
W[eye_idx, NAMES.index("head")] = 1
W /= np.maximum(W.sum(axis=1, keepdims=True), 1e-9)

# abaixa os braços (pose A -> braços junto ao corpo)
def rot_between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)
for s in "LR":
    u, f = NAMES.index(f"upperarm_{s}"), NAMES.index(f"forearm_{s}")
    direction = J[f] - J[u]
    R = rot_between(direction, np.array([np.sign(J[u, 0]) * 0.13, -1.0, 0.0]))
    w = (W[:, u] + W[:, f])[:, None]
    V = V * (1 - w) + ((V - J[u]) @ R.T + J[u]) * w
    J[f] = (J[f] - J[u]) @ R.T + J[u]

# junta um pouco as pernas
for s in "LR":
    t, sh, ft = (NAMES.index(f"{n}_{s}") for n in ("thigh", "shin", "foot"))
    R = rot_between(J[ft] - J[t], np.array([np.sign(J[t, 0]) * 0.03, -1.0, 0.0]))
    w = W[:, [t, sh, ft]].sum(axis=1)[:, None]
    V = V * (1 - w) + ((V - J[t]) @ R.T + J[t]) * w
    for j in (sh, ft):
        J[j] = (J[j] - J[t]) @ R.T + J[t]
drop = V[body_idx, 1].min()
V[:, 1] -= drop
J[:, 1] -= drop

# suaviza o tronco e o quadril para parecer roupa
F = np.array(faces["body"])
nb = [set() for _ in range(len(V))]
for a, b, c in F:
    nb[a] |= {b, c}; nb[b] |= {a, c}; nb[c] |= {a, b}
torso = W[:, [0, 1, 2]].sum(axis=1) + W[:, [NAMES.index("thigh_L"), NAMES.index("thigh_R")]].sum(axis=1)
sel = [i for i in body_idx if torso[i] > 0.6 and V[i, 1] > 0.62]
for _ in range(8):
    new = V.copy()
    for i in sel:
        new[i] = V[i] * 0.4 + V[list(nb[i])].mean(axis=0) * 0.6
    V = new

def normals(P, T):
    n = np.zeros_like(P)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    for i in range(3):
        np.add.at(n, T[:, i], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

def part_of(bone):
    n = NAMES[bone]
    for key, p in (("head", 1), ("neck", 1), ("upperarm", 2), ("forearm", 3), ("thigh", 4), ("shin", 5), ("foot", 6)):
        if n.startswith(key):
            return p
    return 0

N = normals(V, F)
dom = W.argmax(axis=1)
parts = np.array([part_of(b) for b in dom])
# folga do uniforme
loose = np.isin(parts, [0, 2, 4]) & (V[:, 1] > J[NAMES.index("shin_L"), 1] + 0.1)
V = V + N * (loose * 0.012)[:, None]

P = V[body_idx]
remap = -np.ones(len(V), int); remap[body_idx] = np.arange(len(body_idx))
T = remap[F]

def export(target, name):
    p2, t2 = fast_simplification.simplify(P.astype(np.float32), T.astype(np.int32), target_count=target)
    p2, t2 = np.asarray(p2, float), np.asarray(t2, int)
    src = np.array([body_idx[np.argmin(((P - v) ** 2).sum(axis=1))] for v in p2])
    pos = [p2]; tri = [t2]; source = [src]; part = [parts[src]]
    er = -np.ones(len(V), int); er[eye_idx] = np.arange(len(eye_idx)) + len(p2)
    pos.append(V[eye_idx]); tri.append(er[np.array(faces["helper-l-eye"] + faces["helper-r-eye"])])
    source.append(eye_idx); part.append(np.full(len(eye_idx), 7))
    pos, tri, source, part = np.vstack(pos), np.vstack(tri), np.concatenate(source), np.concatenate(part)
    nrm = normals(pos, tri)
    bones = np.argsort(-W[source], axis=1)[:, :4]
    wts = np.take_along_axis(W[source], bones, axis=1)
    wts /= wts.sum(axis=1, keepdims=True)
    data = {
        "bones": [{"name": b[0], "parent": b[1], "pos": np.round(J[i], 4).tolist()} for i, b in enumerate(BONES)],
        "verts": np.round(pos, 4).ravel().tolist(),
        "normals": np.round(nrm, 3).ravel().tolist(),
        "parts": part.tolist(),
        "skin_bones": bones.ravel().tolist(),
        "skin_weights": np.round(wts, 3).ravel().tolist(),
        "indices": tri[:, ::-1].ravel().tolist(),   # Godot: frente em sentido horário
        "top": float(pos[:, 1].max()),
    }
    json.dump(data, open(os.path.join(ROOT, "..", "assets", "models", name), "w"), separators=(",", ":"))
    print(name, "vértices", len(pos), "triângulos", len(tri))

export(9000, "erick.json")
print({b[0]: np.round(J[i], 2).tolist() for i, b in enumerate(BONES)})
