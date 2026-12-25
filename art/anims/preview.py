"""Contact sheet of clips, drawn from the same maths Roblox uses.  python3 preview.py out.png spec.json [spec.json ...] [--n 8]"""
import json
import sys
import cv2
import numpy as np
from r15 import FLOOR, SIZE, WEAPONS, fk, sample, weapon

VIEWS = {"side": (1, 0.1, 0.0), "game": (0.35, 0.45, 1.0), "front": (-0.45, 0.2, -1.0)}
W, H, SCALE = 230, 230, 24


def boxes(parts, name):
    for part, (R, p) in parts.items():
        if part == "HumanoidRootPart":
            continue
        size = SIZE.get(part) or SIZE[part.replace("Left", "").replace("Right", "")]
        color = (150, 170, 200) if part.startswith("Right") else (190, 150, 130) if part.startswith("Left") else (185, 185, 190)
        yield R, p, size, color
        if part == "Head":
            yield R, p + R @ np.array([0, 0.1, -0.6]), (0.8, 0.25, 0.1), (40, 40, 50)
    if name:
        G, g = weapon(parts, name)
        for size, off, color in WEAPONS[name][2]:
            yield G, g + G @ (np.array(WEAPONS[name][1]) + np.array(off)), size, color


def draw(parts, view, name, label):
    f = np.array(VIEWS[view], float)
    f /= np.linalg.norm(f)
    r = np.cross((0, 1, 0), f)
    r /= np.linalg.norm(r)
    u = np.cross(f, r)
    image = np.full((H, W, 3), 238, np.uint8)

    def px(q):
        return (W / 2 + q @ r * SCALE, H * 0.5 - (q @ u) * SCALE)

    ground = [np.array([x, FLOOR, z]) for x, z in ((-2.5, -4), (2.5, -4), (2.5, 2), (-2.5, 2))]
    cv2.fillConvexPoly(image, np.array([px(q) for q in ground], np.int32), (215, 222, 215), cv2.LINE_AA)
    faces = []
    for R, p, size, color in boxes(parts, name):
        half = np.array(size) / 2
        for axis in range(3):
            for sign in (-1, 1):
                n = R[:, axis] * sign
                if n @ f <= 0:
                    continue
                a, b = [i for i in range(3) if i != axis]
                c = p + n * half[axis]
                quad = [c + R[:, a] * half[a] * i + R[:, b] * half[b] * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                shade = 0.62 + 0.38 * max(0, n @ np.array([0.35, 0.85, 0.4]))
                faces.append((c @ f, [px(q) for q in quad], tuple(float(min(255, v * shade)) for v in color[::-1])))
    for _, quad, color in sorted(faces, key=lambda x: x[0]):
        pts = np.array(quad, np.int32)
        cv2.fillConvexPoly(image, pts, color, cv2.LINE_AA)
        cv2.polylines(image, [pts], True, (70, 70, 75), 1, cv2.LINE_AA)
    cv2.putText(image, label, (4, 14), cv2.FONT_HERSHEY_SIMPLEX, 0.4, (30, 30, 30), 1, cv2.LINE_AA)
    return image


def main():
    args = sys.argv[1:]
    count = 8
    if "--n" in args:
        i = args.index("--n")
        count = int(args[i + 1])
        del args[i : i + 2]
    rows = []
    for path in args[1:]:
        spec = json.load(open(path))
        end = spec["duration"]
        for view in spec.get("sheet", ["side", "game"]):
            times = [end * i / (count - 1) for i in range(count)]
            rows.append(np.hstack([draw(fk(sample(spec, t)), view, spec.get("weapon"), f"{spec['rbx_name'][4:]} {t:.2f}") for t in times]))
    cv2.imwrite(args[0], np.vstack(rows))


if __name__ == "__main__":
    main()
