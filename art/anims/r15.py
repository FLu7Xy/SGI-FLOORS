"""R15 body in Roblox space: forward kinematics, a pose solver and a fast preview. No Blender needed.

Numbers are read from Players:CreateHumanoidModelFromDescriptionAsync (R15, empty description, 2026-12-24).
Space: HumanoidRootPart at the origin, +X right, +Y up, -Z forward. The floor is at y = -3.19.
Angles in specs use the sfa-anim-forge convention: limbs X negative = forward, body X positive = leans back.
"""
import math
import numpy as np
from scipy.optimize import least_squares

# joint: parent part, child part, pivot in the parent, pivot in the child
JOINTS = [
    ("LowerTorso", "HumanoidRootPart", (0, -1, 0), (0, -0.2002, 0)),
    ("UpperTorso", "LowerTorso", (0, 0.2003, 0), (0, -0.849, 0)),
    ("Head", "UpperTorso", (0, 0.849, 0), (0, -0.5758, 0)),
    ("LeftUpperArm", "UpperTorso", (-0.9716, 0.5975, 0), (0.5005, 0.4189, 0)),
    ("LeftLowerArm", "LeftUpperArm", (0, -0.3549, 0), (0, 0.2748, 0)),
    ("LeftHand", "LeftLowerArm", (0, -0.5322, 0), (0, 0.1316, 0)),
    ("RightUpperArm", "UpperTorso", (0.9716, 0.5975, 0), (-0.5005, 0.4189, 0)),
    ("RightLowerArm", "RightUpperArm", (0, -0.355, 0), (0, 0.2747, 0)),
    ("RightHand", "RightLowerArm", (0, -0.5322, 0), (0, 0.1316, 0)),
    ("LeftUpperLeg", "LowerTorso", (-0.4979, -0.2002, 0), (0, 0.4714, 0)),
    ("LeftLowerLeg", "LeftUpperLeg", (0, -0.4493, 0), (0, 0.4132, 0)),
    ("LeftFoot", "LeftLowerLeg", (0, -0.5965, 0), (0, 0.106, 0)),
    ("RightUpperLeg", "LowerTorso", (0.4979, -0.2002, 0), (0, 0.4714, 0)),
    ("RightLowerLeg", "RightUpperLeg", (0, -0.4492, 0), (0, 0.4134, 0)),
    ("RightFoot", "RightLowerLeg", (0, -0.5965, 0), (0, 0.106, 0)),
]
SIZE = {
    "LowerTorso": (1.99, 0.4, 1.0), "UpperTorso": (1.94, 1.7, 1.0), "Head": (1.16, 1.18, 1.16),
    "UpperArm": (1.0, 1.24, 1.0), "LowerArm": (1.0, 1.12, 1.0), "Hand": (0.98, 0.32, 1.03),
    "UpperLeg": (0.99, 1.36, 0.97), "LowerLeg": (0.99, 1.3, 0.97), "Foot": (1.0, 0.31, 1.0),
}
FLOOR = -3.1924
BODY = {"LowerTorso", "UpperTorso", "Head"}

# Weapon in the hand, as CombatService.showWeapon does it: (length of the part, model offset, boxes)
WEAPONS = {
    "Baton": (4.0, (0, 0, 0), [((0.4, 0.4, 1.3), (0, 0, 1.35), (120, 85, 60)), ((0.6, 0.6, 2.7), (0, 0, -0.65), (240, 215, 80))]),
    "Blaster": (2.6, (0, 0.42, 0.35), [((0.5, 0.6, 2.56), (0, 0.0, -0.08), (225, 225, 215)), ((0.55, 0.35, 0.5), (0, 0.1, -1.2), (240, 215, 80)), ((0.3, 0.7, 0.4), (0, -0.4, 0.2), (60, 70, 80))]),
}


def rot(rx, ry, rz):
    """CFrame.Angles(0,0,rz) * CFrame.Angles(0,ry,0) * CFrame.Angles(rx,0,0), degrees"""
    x, y, z = (math.radians(v) for v in (rx, ry, rz))
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Z @ Y @ X


def spec_rot(joint, r):
    return rot(*r) if joint in BODY else rot(-r[0], -r[1], r[2])


def fk(pose):
    """pose: joint -> (3x3 rotation, offset) in Roblox space. Returns part -> (R, position)."""
    out = {"HumanoidRootPart": (np.eye(3), np.zeros(3))}
    for child, parent, a, b in JOINTS:
        R0, p0 = out[parent]
        T, off = pose.get(child, (np.eye(3), np.zeros(3)))
        R = R0 @ T
        out[child] = (R, p0 + R0 @ (np.array(a) + off) - R @ np.array(b))
    return out


GRIP = rot(-90, 0, 0)


def weapon(parts, name):
    """Frame of the weapon part: its -Z is the direction it points."""
    R, p = parts["RightHand"]
    W = R @ GRIP
    return W, p + W @ np.array([0, 0, -WEAPONS[name][0] / 2 + 0.4])


def slerp(A, B, f):
    D = A.T @ B
    angle = math.acos(max(-1, min(1, (np.trace(D) - 1) / 2)))
    if angle < 1e-6:
        return A
    axis = np.array([D[2, 1] - D[1, 2], D[0, 2] - D[2, 0], D[1, 0] - D[0, 1]]) / (2 * math.sin(angle))
    a, K = angle * f, np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return A @ (np.eye(3) + math.sin(a) * K + (1 - math.cos(a)) * K @ K)


# Roblox: PoseEasingStyle.Cubic
EASE = {
    "in": lambda f: f**3,
    "out": lambda f: 1 - (1 - f) ** 3,
    "smooth": lambda f: 4 * f**3 if f < 0.5 else 1 - (2 - 2 * f) ** 3 / 2,
    "linear": lambda f: f,
}
NAME = {"TORSO": "LowerTorso", "UpTorso": "UpperTorso", "HEAD": "Head"}
for side, long in (("R", "Right"), ("L", "Left")):
    for limb in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"):
        NAME[f"FK_{limb}.{side}"] = long + limb


def key_pose(bones):
    pose = {}
    for bone, data in bones.items():
        if bone == "ROOT":
            x, y, z = data["loc"]
            R = pose.get("LowerTorso", (np.eye(3), None))[0]
            pose["LowerTorso"] = (R, np.array([x, z, -y], float))
        else:
            joint = NAME[bone]
            off = pose.get(joint, (None, np.zeros(3)))[1]
            pose[joint] = (spec_rot(joint, data["rot"]), off)
    return pose


def sample(spec, t):
    """The pose Roblox shows at time t: slerp between keys with the key's easing."""
    keys = spec["keyframes"]
    pose = {}
    for joint in {j for k in keys for j in key_pose(k["bones"])}:
        ks = [(k["t"], k.get("ease", "smooth"), key_pose(k["bones"])[joint]) for k in keys if joint in key_pose(k["bones"])]
        if t <= ks[0][0]:
            pose[joint] = ks[0][2]
        elif t >= ks[-1][0]:
            pose[joint] = ks[-1][2]
        else:
            for a, b in zip(ks, ks[1:]):
                if a[0] <= t <= b[0]:
                    f = EASE[a[1]]((t - a[0]) / (b[0] - a[0]))
                    pose[joint] = (slerp(a[2][0], b[2][0], f), a[2][1] + (b[2][1] - a[2][1]) * f)
                    break
    return pose


def solve_arm(side, bones, pos, seed, direction=None, up=None, stiff=0.004):
    """Angles that put the hand centre at pos and, if given, the weapon along direction with its top to up.
    Runs once per key while authoring; the result is written into the spec as plain angles."""
    S = "R" if side == "Right" else "L"
    names = [f"FK_UpperArm.{S}", f"FK_LowerArm.{S}", f"FK_Hand.{S}"]
    pos = np.array(pos, float)

    def unpack(v):
        return {names[0]: {"rot": list(v[0:3])}, names[1]: {"rot": [v[3], 0, 0]}, names[2]: {"rot": list(v[4:7])}}

    def error(v):
        parts = fk(key_pose({**bones, **unpack(v)}))
        R, p = parts[side + "Hand"]
        e = list((p - pos) * 3)
        if direction is not None:
            d = np.array(direction, float)
            d /= np.linalg.norm(d)
            W = R @ GRIP
            e += list((-W[:, 2] - d) * 2)
            if up is not None:
                u = np.array(up, float)
                u -= d * u.dot(d)
                e += list((W[:, 1] - u / np.linalg.norm(u)) * 1.0)
        rest = np.array(seed, float)
        weight = np.array([1, 1, 1, 1, 2, 2, 2]) * stiff
        e += list((v - rest) * weight)
        return e

    low = [-230, -120, -150, -150, -75, -70, -60]
    high = [100, 120, 150, -2, 60, 70, 60]
    start = np.clip(seed, np.array(low) + 1, np.array(high) - 1)
    v = least_squares(error, start, bounds=(low, high)).x
    parts = fk(key_pose({**bones, **unpack(v)}))
    miss = float(np.linalg.norm(parts[side + "Hand"][1] - pos))
    return {k: {"rot": [round(float(a), 1) for a in d["rot"]]} for k, d in unpack(v).items()}, list(v), miss
