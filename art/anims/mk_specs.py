"""Writes the clip specs of SGI FLOORS.  python3 mk_specs.py
A key pose says where the weapon hand is and where the weapon points; r15.solve_arm turns that into plain joint angles once.
Space: +X right, +Y up, -Z forward, 0 = HumanoidRootPart (floor at -3.19). Times are multiples of 1/30 s."""
import json
import os
from r15 import BODY, FLOOR, NAME, WEAPONS, fk, key_pose, solve_arm, weapon
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(HERE, "specs"), exist_ok=True)
ARMS = ["RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand"]
UPPER = ["UpperTorso", "Head"] + ARMS
SEED_R = [-40, 0, 5, -50, 0, 0, 0]
SEED_L = [-20, 0, -5, -30, 0, 0, 0]


def f(n):
    return round(n / 30, 4)


def prop(name):
    """The same boxes for the Blender render. Bone space: +Y runs down the fingers, so the prop is turned around."""
    length, off, parts = WEAPONS[name]
    return {
        "name": name, "attach": "RightHand",
        "grip_bone": {"pos": [0, 0.1316 + length / 2 - 0.4, 0], "rot": [0, 180, 0]},
        "parts": [
            {"name": f"{name}{i}", "size": list(size), "pos": [a + b for a, b in zip(off, at)], "colour": [v / 255 for v in color]}
            for i, (size, at, color) in enumerate(parts)
        ],
        "points": {"tip": [0, length / 2, 0]},
    }


class Clip:
    def __init__(self, name, intent, weapon=None, loop=False, priority="Action2", pose_only=UPPER, markers=None, sheet=None):
        self.spec = {
            "name": name, "rbx_name": "SGI_" + name, "_intent": intent, "fps": 30, "duration": 0, "loop": loop,
            "priority": priority, "markers": markers or {}, "weapon": weapon, "sheet": sheet or ["side", "game"],
            "w": 640, "h": 560, "margin": 1.12, "plain": True, "preview": True, "report": True,
            "views": {"side": [1.0, 0.0, 0.0], "tq": [0.92, 0.38, 0.14]},
            "properties": {"ARM_IK_FK.L": 0.0, "ARM_IK_FK.R": 0.0, "LEG_IK_FK.L": 0.0, "LEG_IK_FK.R": 0.0},
            "keyframes": [],
        }
        if weapon:
            self.spec["prop"] = prop(weapon)
        if pose_only:
            self.spec["pose_only"] = pose_only
        self.seed = {"Right": SEED_R, "Left": SEED_L}
        self.weapon = weapon

    def key(self, frame, ease, note, torso=None, head=None, right=None, left=None, bones=None):
        b = {}
        if torso:
            b["UpTorso"] = {"rot": list(torso)}
        if head:
            b["HEAD"] = {"rot": list(head)}
        b.update({k: {"rot": list(v)} if len(v) == 3 and k != "ROOT" else {"loc": list(v)} for k, v in (bones or {}).items()})
        for side, want in (("Right", right), ("Left", left)):
            if want is None:
                continue
            if "angles" in want:
                S = side[0]
                a = want["angles"]
                b[f"FK_UpperArm.{S}"], b[f"FK_LowerArm.{S}"] = {"rot": a[0:3]}, {"rot": [a[3], 0, 0]}
                b[f"FK_Hand.{S}"] = {"rot": a[4:7] if len(a) > 4 else [0, 0, 0]}
                self.seed[side] = (a + [0, 0, 0])[:7]
                continue
            got, v, miss = solve_arm(side, b, want["pos"], want.get("seed", self.seed[side]), want.get("dir"), want.get("up"))
            self.seed[side] = v
            b.update(got)
            if miss > 0.12:
                print(f"  {self.spec['name']} {note}: {side} hand misses by {miss:.2f}")
        if self.weapon:
            G, g = weapon(fk(key_pose(b)), self.weapon)
            tip = g + G @ np.array([0, 0, -WEAPONS[self.weapon][0] / 2])
            low = "  UNDER THE FLOOR" if tip[1] < FLOOR else ""
            print(f"  {self.spec['name']:<12} f{frame:<3} points {np.round(-G[:, 2], 2)}  tip {np.round(tip, 1)} {note}{low}")
        self.spec["keyframes"].append({"t": f(frame), "ease": ease, "_note": note, "bones": b})
        return b

    def copy_first(self, frame, ease="smooth", note="back to the hold"):
        self.repeat(self.spec["keyframes"][0]["bones"], frame, ease, note)

    def repeat(self, bones, frame, ease, note):
        self.spec["keyframes"].append({"t": f(frame), "ease": ease, "_note": note, "bones": json.loads(json.dumps(bones))})

    def save(self):
        self.spec["duration"] = self.spec["keyframes"][-1]["t"]
        with open(os.path.join(HERE, "specs", self.spec["name"] + ".json"), "w") as out:
            json.dump(self.spec, out, indent=1)


exec(open(os.path.join(HERE, "clips.py")).read())


# ---------------------------------------------------------------- the same clips as one Studio tool
def luau():
    """tools/studio/BuildAnims.luau: joint angles in Roblox's own axes, ready to become KeyframeSequences."""
    def num(v):
        return ("%.1f" % (v + 0.0)).rstrip("0").rstrip(".") if abs(v) >= 0.05 else "0"

    short = {j: "".join(c for c in j if c.isupper()) for j in set(NAME.values())}  # RightUpperArm -> RUA
    short.update({"LeftLowerArm": "LFA", "RightLowerArm": "RFA", "LeftLowerLeg": "LSH", "RightLowerLeg": "RSH"})
    short.update({"LowerTorso": "LT", "UpperTorso": "UT", "Head": "HE", "LeftUpperLeg": "LTH", "RightUpperLeg": "RTH"})
    out = []
    for path in sorted(os.listdir(os.path.join(HERE, "specs"))):
        spec = json.load(open(os.path.join(HERE, "specs", path)))
        rows = []
        for k in spec["keyframes"]:
            marks = [m for m, t in spec["markers"].items() if abs(t - k["t"]) < 1e-6]
            words = ["%d %s %s" % (round(k["t"] * 30), k["ease"], marks[0] if marks else "-")]
            for bone, data in k["bones"].items():
                if bone == "ROOT":
                    x, y, z = data["loc"]
                    words.append("Root %s %s %s" % (round(x, 3), round(z, 3), round(-y, 3)))
                    continue
                r = data["rot"]
                if NAME[bone] not in BODY:
                    r = [-r[0], -r[1], r[2]]
                words.append(short[NAME[bone]] + " " + " ".join(num(v) for v in r))
            rows.append('\t\t"%s",' % ", ".join(words))
        out.append('\t{\n\t\t"%s",\n\t\t"%s",\n\t\t%s,\n%s\n\t},' % (spec["rbx_name"], spec["priority"], str(spec["loop"]).lower(), "\n".join(rows)))
    template = open(os.path.join(HERE, "BuildAnims.template.luau")).read()
    target = os.path.join(HERE, "..", "..", "tools", "studio", "BuildAnims.luau")
    open(target, "w").write(template.replace("--CLIPS--", "\n".join(out)))


luau()
