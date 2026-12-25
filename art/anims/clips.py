# The key poses. Read by mk_specs.py.

# ---------------------------------------------------------------- holds
BATON = dict(pos=(1.5, -0.35, -0.85), dir=(-0.12, 0.62, -0.78))
c = Clip("BatonHold", "Baton held ready in front of the right hip, pointing up and forward, breathing a little.", "Baton", True, "Action", ["RightUpperArm", "RightLowerArm", "RightHand"])
c.key(0, "smooth", "ready", right=BATON)
c.key(24, "smooth", "breath in", right=dict(pos=(1.52, -0.29, -0.87), dir=(-0.12, 0.66, -0.75)))
c.copy_first(48, note="ready")
c.save()
baton_hold = c.spec["keyframes"][0]["bones"]

GUN = dict(pos=(0.46, 0.45, -1.2), dir=(0, 0, -1), up=(0, 1, 0), seed=[-70, 0, -30, -20, 0, 0, 20])
GUN_L = dict(pos=(-0.42, 0.36, -1.22), seed=[-70, 0, 30, -20, 0, 0, 0])
c = Clip("GunHold", "Blaster held in both hands at chest height, pointing straight forward, breathing a little.", "Blaster", True, "Action", ARMS)
c.key(0, "smooth", "ready", right=GUN, left=GUN_L)
c.key(24, "smooth", "breath in", right=dict(GUN, pos=(0.46, 0.5, -1.18)), left=dict(GUN_L, pos=(-0.42, 0.41, -1.2)))
c.copy_first(48, note="ready")
c.save()
gun_hold = c.spec["keyframes"][0]["bones"]

# ---------------------------------------------------------------- normal attacks
REST_L = dict(angles=[-14, 0, -8, -22])
c = Clip("Swing", "Fast flat cut from the right shoulder across the chest to the left hip, the whole upper body turns with it.", "Baton", markers={"Hit": f(4)})
c.key(0, "smooth", "ready", (0, 0, 0), (0, 0, 0), BATON, REST_L)
c.key(2, "in", "wind up over the right shoulder", (6, -34, 0), (-2, 28, 0), dict(pos=(2.05, 0.95, 0.35), dir=(0.45, 0.72, 0.5)), dict(angles=[-52, 0, 14, -40]))
c.key(4, "out", "HIT, baton straight ahead", (-12, 14, 0), (4, -10, 0), dict(pos=(0.85, 0.35, -1.45), dir=(0.1, -0.02, -1)), dict(angles=[10, 0, -28, -40]))
c.key(7, "smooth", "follow through past the left hip", (-14, 48, 0), (6, -36, 0), dict(pos=(-0.35, -0.25, -1.25), dir=(-0.93, -0.3, -0.2)), dict(angles=[34, 0, -34, -34]))
c.copy_first(13)
c.save()

c = Clip("SwingBack", "The answer to Swing: a backhand cut from the left hip up to the right, so held attacks flow left and right.", "Baton", markers={"Hit": f(4)})
c.key(0, "smooth", "ready", (0, 0, 0), (0, 0, 0), BATON, REST_L)
c.key(2, "in", "wind up at the left side", (-4, 42, 0), (2, -34, 0), dict(pos=(-0.3, 0.1, -1.15), dir=(-0.85, 0.45, 0.25)), dict(angles=[26, 0, -30, -40]))
c.key(4, "out", "HIT, baton straight ahead", (-10, -8, 0), (4, 6, 0), dict(pos=(0.95, 0.45, -1.4), dir=(-0.1, 0.02, -1)), dict(angles=[-20, 0, -14, -40]))
c.key(7, "smooth", "follow through up to the right", (4, -44, 0), (0, 34, 0), dict(pos=(2.3, 0.7, -0.35), dir=(0.88, 0.3, 0.35)), dict(angles=[-58, 0, 10, -46]))
c.copy_first(13)
c.save()

c = Clip("GunFire", "One shot: the blaster snaps up and back, then settles straight away because the next shot comes after 0.2 s.", "Blaster")
c.key(0, "out", "ready", (0, 0, 0), (0, 0, 0), GUN, GUN_L)
c.key(1, "out", "kick", (7, -3, 0), (-3, 2, 0), dict(pos=(0.5, 0.72, -0.86), dir=(0, 0.34, -1), up=(0, 1, 0.3)), dict(pos=(-0.38, 0.56, -0.9)))
c.copy_first(6, note="settled")
c.save()

# ---------------------------------------------------------------- strong attacks
c = Clip("HeavyMelee", "Both hands lift the baton high behind the head, hang there for a moment, then smash it down in front of the feet with the whole back.", "Baton", markers={"Hit": f(12)})
c.key(0, "smooth", "ready", (0, 0, 0), (0, 0, 0), BATON, REST_L)
c.key(6, "out", "lifted over the head", (16, -8, 0), (-8, 6, 0), dict(pos=(0.55, 2.35, 0.1), dir=(-0.05, 0.75, 0.66), seed=[-190, 0, -20, -30, 0, 0, 0]), dict(pos=(-0.4, 2.2, 0.0), seed=[-190, 0, 20, -30, 0, 0, 0]))
c.key(9, "in", "hangs, coiled", (22, -10, 0), (-12, 8, 0), dict(pos=(0.55, 2.4, 0.45), dir=(-0.05, 0.35, 0.94)), dict(pos=(-0.4, 2.25, 0.35)))
c.key(12, "out", "HIT, smashed down", (-34, 4, 0), (18, -2, 0), dict(pos=(0.42, -0.3, -1.75), dir=(0, -0.42, -0.9)), dict(pos=(-0.5, -0.25, -1.7)))
c.key(15, "smooth", "drives through", (-42, 6, 0), (24, -4, 0), dict(pos=(0.4, -0.85, -1.6), dir=(0, -0.38, -0.92)), dict(pos=(-0.5, -0.8, -1.55)))
c.key(19, "smooth", "stays low for a moment", (-38, 5, 0), (22, -3, 0), dict(pos=(0.4, -0.75, -1.6), dir=(0, -0.33, -0.94)), dict(pos=(-0.5, -0.7, -1.55)))
c.copy_first(28)
c.save()

CHARGE = dict(pos=(0.95, 0.3, -0.62), dir=(0, 0.03, -1), up=(0, 1, 0), seed=[-10, 0, -10, -80, 0, 0, 10])
CHARGE_L = dict(pos=(0.12, 0.3, -1.25), seed=[-60, 0, 50, -30, 0, 0, 0])
c = Clip("GunCharge", "Blaster pulled back against the chest, body coiled behind it, everything trembles while it loads up.", "Blaster", True)
c.key(0, "smooth", "coiled", (-6, -24, 0), (4, 22, 0), CHARGE, CHARGE_L)
c.key(2, "smooth", "tremble up", (-7, -25.5, 0.8), (4.5, 23, 0), dict(CHARGE, pos=(0.98, 0.36, -0.58), dir=(0.03, 0.07, -1)), dict(CHARGE_L, pos=(0.15, 0.36, -1.2)))
c.key(4, "smooth", "tremble side", (-5.5, -23, -0.8), (3.5, 21.5, 0), dict(CHARGE, pos=(0.92, 0.27, -0.6), dir=(-0.03, 0.01, -1)), dict(CHARGE_L, pos=(0.1, 0.27, -1.23)))
c.key(6, "smooth", "tremble back", (-6.8, -24.8, 0.4), (4.2, 22.4, 0), dict(CHARGE, pos=(0.97, 0.32, -0.55), dir=(0.01, 0.05, -1)), dict(CHARGE_L, pos=(0.14, 0.32, -1.18)))
c.copy_first(8, note="coiled")
c.save()
charge = c.spec["keyframes"][0]["bones"]

c = Clip("ChargedShot", "The loaded shot: arms punch forward, then the recoil throws the blaster over the shoulder and bends the whole back.", "Blaster")
c.repeat(charge, 0, "in", "coiled")
c.key(2, "out", "punches forward, SHOT", (-10, 6, 0), (6, -4, 0), dict(pos=(0.42, 0.5, -1.28), dir=(0, 0, -1), up=(0, 1, 0), seed=[-70, 0, -30, -20, 0, 0, 20]), GUN_L)
c.key(5, "out", "thrown back", (24, -14, 0), (-10, 10, 0), dict(pos=(0.75, 1.75, -0.55), dir=(0.05, 0.85, -0.5), up=(0, 0.5, 0.85), seed=[-130, 0, -20, -30, 0, 0, 0]), dict(pos=(-0.6, 1.25, -0.95)))
c.key(9, "smooth", "hangs at the top", (20, -12, 0), (-8, 8, 0), dict(pos=(0.72, 1.6, -0.65), dir=(0.05, 0.74, -0.67), up=(0, 0.67, 0.74)), dict(pos=(-0.6, 1.1, -1.0)))
c.repeat({"UpTorso": {"rot": [0, 0, 0]}, "HEAD": {"rot": [0, 0, 0]}, **gun_hold}, 19, "smooth", "ready")
c.save()

# ---------------------------------------------------------------- dash
c = Clip("Dash", "Shot forward like a sprinter out of the blocks: body flat, front knee high, arms thrown back, then the feet catch the ground.", None, priority="Action3", pose_only=None, sheet=["side", "front"])
c.key(0, "out", "drops into it", (-6, 0, 0), (10, 0, 0), dict(angles=[24, 0, 40, -70, -30, 0, 0]), dict(angles=[10, 0, -12, -40]),
      {"ROOT": (0, 0, -0.03), "TORSO": (-10, 0, 0), "FK_UpperLeg.R": (-40, 0, 0), "FK_LowerLeg.R": (55, 0, 0), "FK_Foot.R": (-10, 0, 0), "FK_UpperLeg.L": (12, 0, 0), "FK_LowerLeg.L": (20, 0, 0), "FK_Foot.L": (10, 0, 0)})
c.key(2, "smooth", "full stretch", (-22, 8, 0), (38, -6, 0), dict(angles=[72, 0, 24, -10, 8, 0, 0]), dict(angles=[62, 0, -26, -16]),
      {"ROOT": (0, 0, -0.29), "TORSO": (-28, 0, 0), "FK_UpperLeg.R": (-72, 0, 0), "FK_LowerLeg.R": (92, 0, 0), "FK_Foot.R": (6, 0, 0), "FK_UpperLeg.L": (64, 0, 0), "FK_LowerLeg.L": (14, 0, 0), "FK_Foot.L": (34, 0, 0)})
c.key(5, "in", "flies, legs still opening", (-24, 10, 0), (40, -8, 0), dict(angles=[80, 0, 26, -6, 14, 0, 0]), dict(angles=[70, 0, -30, -10]),
      {"ROOT": (0, 0, -0.23), "TORSO": (-30, 0, 0), "FK_UpperLeg.R": (-80, 0, 0), "FK_LowerLeg.R": (80, 0, 0), "FK_Foot.R": (4, 0, 0), "FK_UpperLeg.L": (72, 0, 0), "FK_LowerLeg.L": (22, 0, 0), "FK_Foot.L": (40, 0, 0)})
c.key(8, "smooth", "coming down, weapon arm swings around the side", (-10, 5, 0), (20, -4, 0), dict(angles=[34, 0, 58, -34, 0, 0, 0]), dict(angles=[22, 0, -32, -30]),
      {"ROOT": (0, 0, -0.2), "TORSO": (-12, 0, 0), "FK_UpperLeg.R": (-68, 0, 0), "FK_LowerLeg.R": (56, 0, 0), "FK_Foot.R": (12, 0, 0), "FK_UpperLeg.L": (48, 0, 0), "FK_LowerLeg.L": (34, 0, 0), "FK_Foot.L": (20, 0, 0)})
c.key(10, "smooth", "front foot catches the ground", (4, 0, 0), (0, 0, 0), dict(angles=[-14, 0, 20, -66, -30, 0, 0]), dict(angles=[-26, 0, -26, -44]),
      {"ROOT": (0, 0, -0.21), "TORSO": (6, 0, 0), "FK_UpperLeg.R": (-52, 0, 0), "FK_LowerLeg.R": (30, 0, 0), "FK_Foot.R": (16, 0, 0), "FK_UpperLeg.L": (22, 0, 0), "FK_LowerLeg.L": (42, 0, 0), "FK_Foot.L": (0, 0, 0)})
c.save()
