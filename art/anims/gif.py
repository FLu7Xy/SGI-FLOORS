"""All attack clips side by side at real speed.  python3 gif.py sheets/clips.gif"""
import json
import os
import sys
import cv2
import numpy as np
from PIL import Image
from preview import draw
from r15 import fk, sample

HERE = os.path.dirname(os.path.abspath(__file__))
SHOW = [("Swing", "game"), ("SwingBack", "game"), ("HeavyMelee", "side"), ("Dash", "side"), ("GunFire", "side"), ("GunCharge", "game"), ("ChargedShot", "side"), ("BatonHold", "game")]
FPS, SECONDS = 25, 1.6
frames = []
for i in range(int(FPS * SECONDS)):
    tiles = []
    for name, view in SHOW:
        spec = json.load(open(os.path.join(HERE, "specs", name + ".json")))
        t = i / FPS
        t = t % spec["duration"] if spec["loop"] else min(t, spec["duration"])
        tiles.append(draw(fk(sample(spec, t)), view, spec["weapon"] or "Baton", name))
    grid = np.vstack([np.hstack(tiles[:4]), np.hstack(tiles[4:])])
    frames.append(Image.fromarray(cv2.cvtColor(grid, cv2.COLOR_BGR2RGB)))
palette = frames[8].quantize(128)
frames = [f.quantize(palette=palette, dither=0) for f in frames]
frames[0].save(sys.argv[1], save_all=True, append_images=frames[1:], duration=1000 // FPS, loop=0)
