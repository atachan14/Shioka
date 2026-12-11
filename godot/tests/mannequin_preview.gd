extends Node
## Windowed helper (not headless): renders the 3D mannequin's 5HP, one PNG per frame, and one
## PNG per action pose (pose_*.png, 400 px per meter, root 500 px from the left), and both
## walks frame by frame (walk0_* forward, walk1_* back). Run:
##   Godot_v4.7.2-stable_win64_console.exe --path godot res://tests/mannequin_preview.tscn -- <out_dir> [6LP | Idle]
## Frames: idle for 20, the move's 40, idle for 20. 560 px per meter, floor 100 px above the bottom.

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var vp := SubViewport.new()
	vp.size = Vector2i(1120, 1120)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	cam.position = Vector3(0.36, 1.0 - 100.0 / 560.0, 10)
	vp.add_child(cam)
	var body := Mannequin.new()
	vp.add_child(body)
	body.apply_pose(MannequinMotions.idle(0.0))
	body.reset_hair()
	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[1] == "Idle":
		# Only the stance: idle.png at time 0.
		body.apply_pose(MannequinMotions.idle(0.0))
		body.reset_hair()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("idle.png"))
		get_tree().quit()
		return
	if args.size() > 1 and args[1] == "6LPvar":
		# Trial 6LP wind-ups next to the hit, one PNG each (var_<name>.png); not used in the game.
		# Earlier trials (hit stances, feet, twisted wind-ups, elbow eases) are in the git history of this file.
		# The lead-in from the anatomical stance: no twist, the left elbow slides out from behind the
		# back first and the hand trails; the hit snaps the forearm out. The legs are near the hit: wide,
		# the weight ahead of the middle, the front foot just off the floor. Arms are set by joint angles
		# in the chest frame (see _arm); the right arm keeps the stance's chest-frame arm.
		var M := MannequinMotions
		# Halfway between the stance and the hit: the stance width, the weight and the body turn are
		# about midway, and the front foot is up (about 10 cm) so the step is still to come.
		var lead := M.pose({"hip": Vector3(.05, .81, .01), "pelvis": Vector3(4, 68, 0), "waist": Vector3(4, 74, 0), "chest": Vector3(10, 80, 0), "head": Vector3(2, 10, 0),
			"footL": Vector3(.25, .27, -.03), "toeL": Vector3(15, 75, 0), "kneeL": 100.0,
			"footR": Vector3(-.22, .16, .05), "toeR": Vector3(0, 90, 0), "kneeR": 60.0, "straight": .0, "open": .3, "gripL": .3}, M.idle(0.0))
		# The right arm halfway between the stance (hands behind) and the hit (hanging loosely).
		lead = _arm_ang(lead, "R", 15, 15, -50, -10)
		var vars := {"0_stance": M.idle(0.0)}
		# [name, extension (+ back), abduction (+ out), forearm pitch from hanging (+ forward), forearm out]
		var g := [-10, 47, 10, 12]
		# Hips: the pelvis as at the hit (p1 of baf9755), then tipped forward so the seat goes back, the
		# thighs turned in from the hip joints (toes in, the knees no closer), then more of both.
		var p1 := {"pelvis": Vector3(4, 84, 0), "waist": Vector3(4, 84, 0), "chest": Vector3(10, 84, 0)}
		var hips := {"t0_p1": p1,
			"t1_seat_back": M.pose({"pelvis": Vector3(16, 84, 0), "waist": Vector3(0, 84, 0), "chest": Vector3(13, 84, 0), "hip": Vector3(.04, .81, .01)}, p1),
			"t2_seat_toes_in": M.pose({"pelvis": Vector3(16, 84, 0), "waist": Vector3(0, 84, 0), "chest": Vector3(13, 84, 0), "hip": Vector3(.04, .81, .01),
				"toeL": Vector3(15, 92, 0), "toeR": Vector3(0, 76, 0), "kneeL": 106.0, "kneeR": 56.0}, p1),
			"t3_more": M.pose({"pelvis": Vector3(24, 84, 0), "waist": Vector3(-4, 84, 0), "chest": Vector3(15, 84, 0), "hip": Vector3(.03, .81, .01),
				"toeL": Vector3(15, 100, 0), "toeR": Vector3(0, 70, 0), "kneeL": 110.0, "kneeR": 52.0}, p1)}
		for k: String in hips:
			vars[k] = _arm_ang(_arm_ang(M.pose(hips[k], lead), "R", 15, 15, -50, -10), "L", g[0], g[1], g[2], g[3])
		# Arms on t2: g's shoulder angle with a sharper elbow, and the new shrug key dropping both shoulders.
		var l2 := _arm_ang(M.pose(hips["t2_seat_toes_in"], lead), "R", 15, 15, -50, -10)
		var drop := _arm_ang(M.pose({"shrugR": -.03, "shrugL": -.03}, M.pose(hips["t2_seat_toes_in"], lead)), "R", 15, 15, -50, -10)
		vars["v_bend55"] = _arm_ang(l2, "L", -10, 47, 10, -8)
		vars["w_bend55_drop"] = _arm_ang(drop, "L", -10, 47, 10, -8)
		vars["x_bend75_drop"] = _arm_ang(drop, "L", -10, 47, 10, -28)
		# Two lead-in drawings for the 9 startup frames: w as it is, then the stance and the weight
		# moved further toward the hit (front foot still just off the floor), at two amounts.
		for m in [["y1_closer", .35], ["y2_closer", .65]]:
			var t: float = m[1]
			var hit := M._6lp_strike()
			var moved := M.pose({"hip": lerp(Vector3(.04, .81, .01), Vector3(hit.hip.x, hit.hip.y, 0), t),
				"footL": lerp(Vector3(.25, .27, -.03), Vector3(.46, .19, -.02), t), "footR": lerp(Vector3(-.22, .16, .05), Vector3(-.34, .16, .04), t),
				"kneeR": lerp(56.0, 85.0, t), "toeR": lerp(Vector3(0, 76, 0), Vector3(0, 100, 0), t), "kneeL": lerp(106.0, 90.0, t)}, M.pose({"shrugR": -.03, "shrugL": -.03}, M.pose(hips["t2_seat_toes_in"], lead)))
			vars[m[0]] = _arm_ang(_arm_ang(moved, "R", 15, 15, -50, -10), "L", -10, 47, 10, -8)
		vars["0w_lead1"] = M._6lp_lead1()
		vars["0y_lead2"] = M._6lp_lead2()
		vars["z_hit"] = M._6lp_impact()
		for name_: String in vars:
			body.apply_pose(vars[name_])
			body.reset_hair()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join("var_%s.png" % name_))
		get_tree().quit()
		return
	if args.size() > 1 and args[1] == "2HKvar":
		# Trial key poses for the new 2HK (split kick, after the old 2MK concept art), one PNG each
		# (var_<name>.png); not used in the game. From the crouch she drops into a full straddle split with
		# her back to the camera: the right leg slides out along the floor to the opponent (the hit), the
		# left leg back, the hips nearly on the floor.
		var M := MannequinMotions
		var cr := M.crouch()
		var vars := {"0_crouch": cr}
		# v2: the legs stay closed until the split, which is only an instant. As they open the upper body
		# folds forward (away from the camera) and the crossed hands, elbows bent, go down to the floor
		# (hidden by the body). Then the hands push off into a handstand-like jump, the arms uncross to
		# add a turn, and she lands facing the opponent again.
		# 1 (v7: the hips lead to the right and the head stays a little left; both legs knock-kneed: the left
		# pushes the floor gently, riding the body's own fall to the right, and the right rides lightly on that,
		# its toes just touching) (v6: the weight nearer the middle, a little left) (v4): the split kick pivots on the left leg and kicks out to the right, so 1 is the chamber: low on
		# the left leg, the body leaning away to the left over it, the right knee drawn up and in, its foot off
		# the floor by the left shin, the knee pointing to the opponent.
		var k1 := M.pose({"hip": Vector3(.12, .36, 0), "pelvis": Vector3(25, -65, 0), "waist": Vector3(40, -70, -15), "chest": Vector3(45, -75, -25), "head": Vector3(25, -30, -10),
			"footL": Vector3(-.1, .16, -.04), "toeL": Vector3(0, -35, 0), "kneeL": -20.0,
			"footR": Vector3(.36, .2, .05), "toeR": Vector3(-30, -85, 0), "kneeR": -90.0}, cr)
		k1 = M.pose({"handR": Vector3(.32, .24, -.18), "elbowR": Vector3(1, 0, 0), "palmR": Vector3(90, 0, 0), "handL": Vector3(-.1, .26, -.16), "elbowL": Vector3(-1, 0, 0), "palmL": Vector3(90, 0, 0)}, k1)
		vars["1_chamber"] = k1
		# 2: the split (the hit, an instant): folded forward, the hands on the floor (v5: not crossed).
		var k2 := M.pose({"hip": Vector3(.3, .2, 0), "pelvis": Vector3(40, -90, 0), "waist": Vector3(65, -90, 0), "chest": Vector3(80, -90, 0), "head": Vector3(45, 0, 0),
			"footR": Vector3(1.08, .1, 0), "toeR": Vector3(-60, 0, 0), "kneeR": -90.0,
			"footL": Vector3(-.48, .1, 0), "toeL": Vector3(-60, 180, 0), "kneeL": -90.0, "straight": 1.0,
			"handR": Vector3(.5, .06, -.42), "elbowR": Vector3(.6, .3, -1), "palmR": Vector3(90, 0, 0),
			"handL": Vector3(.1, .06, -.42), "elbowL": Vector3(-.6, .3, -1), "palmL": Vector3(90, 0, 0)}, k1)
		vars["2_split_hit"] = k2
		# 2b (v5): the hands re-plant, crossed, close to the body under the shoulders, the back rounds, the hips lift a
		# little and the legs start to close, so the weight goes onto the arms before the handstand.
		var k2b := M.pose({"hip": Vector3(.3, .32, -.02), "pelvis": Vector3(55, -90, 0), "waist": Vector3(85, -90, 0), "chest": Vector3(100, -90, 0), "head": Vector3(60, -20, 0),
			"footR": Vector3(.8, .12, 0), "kneeR": -90.0, "footL": Vector3(-.2, .12, 0), "kneeL": -90.0, "straight": .8,
			"handR": Vector3(.24, .06, -.22), "elbowR": Vector3(1, .2, -.3), "palmR": Vector3(90, 0, 0),
			"handL": Vector3(.38, .06, -.22), "elbowL": Vector3(-1, .2, -.3), "palmL": Vector3(90, 0, 0)}, k2)
		vars["2b_plant"] = k2b
		# 3: the hands push off; hips up over the hands, the legs closing as they swing up (handstand-like).
		var k3 := M.pose({"hip": Vector3(.32, .96, -.25), "pelvis": Vector3(150, -70, -20), "waist": Vector3(158, -70, -15), "chest": Vector3(162, -70, -10), "head": Vector3(150, -60, 0),
			"footR": Vector3(.8, 1.45, -.2), "toeR": Vector3(0, -70, 0), "kneeR": -70.0,
			"footL": Vector3(.4, 1.62, -.2), "toeL": Vector3(0, -70, 0), "kneeL": -70.0, "straight": .5,
			"handR": Vector3(.26, .06, -.3), "elbowR": Vector3(1, 0, 0), "palmR": Vector3(90, 0, 0),
			"handL": Vector3(.38, .06, -.3), "elbowL": Vector3(-1, 0, 0), "palmL": Vector3(90, 0, 0)}, k2b)
		vars["3_handstand"] = k3
		# 3b: coming down out of the handstand, side-on and still turning; the arms uncrossing, legs tucking.
		var k3b := M.pose({"hip": Vector3(.32, .95, -.1), "pelvis": Vector3(60, -50, 0), "waist": Vector3(50, -45, 0), "chest": Vector3(40, -40, 0), "head": Vector3(20, -20, 0),
			"footR": Vector3(.5, .72, -.08), "toeR": Vector3(0, -40, 0), "kneeR": -40.0,
			"footL": Vector3(.28, .78, -.12), "toeL": Vector3(0, -40, 0), "kneeL": -40.0, "straight": 0.0}, k3)
		k3b = M.arm(M.arm(k3b, "R", -70, 70, 20, 60), "L", 50, 70, -10, 60)
		vars["3b_side_turn"] = k3b
		# 4: in the air, upright again and turning back toward the opponent, the arms flung open, knees tucked.
		var k4 := M.pose({"hip": Vector3(.25, .82, 0), "pelvis": Vector3(10, -10, 0), "waist": Vector3(10, 0, 0), "chest": Vector3(5, 10, 0), "head": Vector3(10, 10, 0),
			"footR": Vector3(.3, .4, .08), "toeR": Vector3(30, 0, 0), "kneeR": 0.0,
			"footL": Vector3(.15, .42, -.08), "toeL": Vector3(30, 0, 0), "kneeL": 0.0, "straight": 0.0}, k3b)
		k4 = M.arm(M.arm(k4, "R", 0, 110, -20, 100), "L", 0, 110, -20, 100)
		vars["4_air_turn"] = k4
		# 5: landed in the crouch, facing the opponent.
		vars["5_land"] = cr
		for name_: String in vars:
			body.apply_pose(vars[name_])
			body.reset_hair()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join("var_%s.png" % name_))
		get_tree().quit()
		return
	if args.size() > 1 and args[1] == "5HPvar":
		# Trial key poses for the new 5HP (spinning palm), one PNG each (var_<name>.png); not used in the game.
		# The left foot steps in and takes the weight; the body spins to the left (yaw -) around it like the
		# last turn of a hammer throw, and the right palm heel hits on the way around. The right leg is drawn
		# in to the left leg, kicks out as the follow-through, sweeps round and lands where it was relative
		# to the left foot, so the stance ends one step (S) further forward. Yaws keep counting down past
		# -180 so the poses can be blended into one turn.
		var M := MannequinMotions
		# v2: violent, not a dance. A big step (as long as 6LP's) with the right foot still back; for an
		# instant the upper body coils down to the back (the viewer's left) with the hips folded; then the
		# right leg is drawn in and the body unwinds up and forward (the viewer's right), rising like a
		# hammer throw, and the right palm hits at full stretch. The right leg kicks out, sweeps round and
		# lands just behind the left foot at the stance's spacing, so the stance ends S further forward.
		var S := .40
		var st := M.idle(0.0)
		var FL := Vector3(.06 + S, .16, -.05)
		var vars := {"0_stance": st}
		# v4: like KOF2002's Angel, the whole body carries the energy: low and leaning into the coil, a long
		# diagonal line from the left foot to the palm at the hit, the leg flung high, a low landing.
		# 1: the step lands (v3). The hips close: the pelvis stays side-on and the thighs turn in, the
		# planted left leg a wall; the upper body twists the other way (toward the camera and back) for the
		# coil, not folded. The right arm opens wide to the back, the left hand anywhere in front.
		# v6: the legs and hips from 6LP's held push, a little lower (the pelvis facing the camera, no fold);
		# both knees turned slightly back with the toes the same way; the chest twisted back and tilted down
		# to the back. v7: variant C+D chosen: the pelvis turned with the knees, lower, the chest tilted
		# deep, the face looking up.
		var k1 := M.pose({"hip": Vector3(.14, .65, 0), "pelvis": Vector3(4, 108, 5), "waist": Vector3(8, 120, 22), "chest": Vector3(12, 130, 45), "head": Vector3(-20, 45, 20),
			"footL": FL, "toeL": Vector3(0, 112, 0), "kneeL": 112.0,
			"footR": Vector3(-.3, .16, .04), "toeR": Vector3(0, 110, 0), "kneeR": 110.0, "straight": 0.0, "open": 0.0, "gripR": .3, "gripL": .4, "shrugR": -.02, "shrugL": -.02}, st)
		k1 = M.arm(M.arm(k1, "R", 5, 85, -5, 85), "L", -20, 25, 60, -10)
		vars["1_step_coil"] = k1
		# "5HPvar k1": only variants of pose 1 (the pelvis turned with the knees, the face looking up a little).
		if args.size() > 2 and args[2] == "k1":
			var k1v := {
				"A_pelvis105": {"pelvis": Vector3(2, 105, 0), "waist": Vector3(6, 115, 12), "chest": Vector3(10, 128, 30), "head": Vector3(-8, 45, 8)},
				"B_twist_more": {"pelvis": Vector3(2, 105, 0), "waist": Vector3(4, 125, 8), "chest": Vector3(6, 145, 20), "head": Vector3(-12, 50, 5)},
				"C_tilt_more": {"pelvis": Vector3(2, 110, 5), "waist": Vector3(6, 118, 22), "chest": Vector3(10, 125, 45), "head": Vector3(-15, 45, 20)},
				"D_lower": {"hip": Vector3(.14, .65, 0), "pelvis": Vector3(4, 100, 0), "waist": Vector3(8, 115, 15), "chest": Vector3(12, 132, 32), "head": Vector3(-18, 42, 10), "kneeL": 112.0, "kneeR": 110.0, "toeL": Vector3(0, 112, 0), "toeR": Vector3(0, 110, 0)},
				"E_BC": {"pelvis": Vector3(2, 108, 3), "waist": Vector3(5, 125, 18), "chest": Vector3(8, 145, 40), "head": Vector3(-14, 50, 15)},
				"F_BD": {"hip": Vector3(.14, .65, 0), "kneeL": 112.0, "kneeR": 110.0, "toeL": Vector3(0, 112, 0), "toeR": Vector3(0, 110, 0), "pelvis": Vector3(4, 103, 0), "waist": Vector3(6, 125, 10), "chest": Vector3(8, 148, 22), "head": Vector3(-18, 50, 5)},
				"G_CD": {"hip": Vector3(.14, .65, 0), "kneeL": 112.0, "kneeR": 110.0, "toeL": Vector3(0, 112, 0), "toeR": Vector3(0, 110, 0), "pelvis": Vector3(4, 108, 5), "waist": Vector3(8, 120, 22), "chest": Vector3(12, 130, 45), "head": Vector3(-20, 45, 20)},
				"H_BCD": {"hip": Vector3(.14, .65, 0), "kneeL": 112.0, "kneeR": 110.0, "toeL": Vector3(0, 112, 0), "toeR": Vector3(0, 110, 0), "pelvis": Vector3(4, 106, 3), "waist": Vector3(6, 125, 18), "chest": Vector3(10, 145, 40), "head": Vector3(-20, 50, 15)},
			}
			vars = {}
			for n: String in k1v:
				vars["1" + n] = M.arm(M.arm(M.pose(k1v[n], k1), "R", 5, 85, -5, 85), "L", -20, 25, 60, -10)
		# 2 (v8): from the C+D step. Still low on the left leg, the right foot drawn in beside it; the pelvis
		# starts round to the left first while the chest stays coiled down to the back (the body wrung like
		# a towel), the face up to the opponent. The right arm still trails wide behind.
		var k2 := M.pose({"hip": Vector3(.36, .66, -.02), "pelvis": Vector3(6, 65, 0), "waist": Vector3(10, 100, 20), "chest": Vector3(14, 125, 38), "head": Vector3(-18, 25, 15),
			"toeL": Vector3(0, 60, 0), "kneeL": 60.0,
			"footR": Vector3(.32, .2, .1), "toeR": Vector3(15, 70, 0), "kneeR": 70.0}, k1)
		k2 = M.arm(M.arm(k2, "R", 20, 80, -10, 80), "L", 20, 30, 90, 0)
		vars["2_draw_in"] = k2
		# 3 (v8): rising and unwinding from the hips up; the chest comes up out of the coil, tilting from
		# down-back to up-forward; the straight right arm swung round behind, the right knee coming up.
		var k3 := M.pose({"hip": Vector3(.38, .75, -.04), "pelvis": Vector3(2, 10, -15), "waist": Vector3(0, 45, -35), "chest": Vector3(-5, 75, -50), "head": Vector3(-15, -5, -15),
			"toeL": Vector3(0, 5, 0), "kneeL": 15.0, "straight": .2,
			"footR": Vector3(.4, .36, .04), "toeR": Vector3(20, 0, 0), "kneeR": 0.0}, k2)
		k3 = M.palm(M.arm(M.arm(k3, "R", 40, 70, -20, 70), "L", 10, 15, 130, 10), "R", Vector3(0, 1, 0), Vector3(-1, 0, 0))
		vars["3_rise"] = k3
		# 4: the hit at full stretch: tall on the left leg, leaning back a little, the right arm straight
		# out and slightly up toward the opponent, palm heel forward, fingers up; the left arm pulled in.
		var k4 := M.pose({"hip": Vector3(.4, .88, -.04), "pelvis": Vector3(-10, -60, -15), "waist": Vector3(-15, -70, -20), "chest": Vector3(-20, -75, -30), "head": Vector3(-10, -30, 0),
			"toeL": Vector3(0, -55, 0), "kneeL": -55.0, "straight": .8,
			"footR": Vector3(.62, .55, -.05), "toeR": Vector3(20, -60, 0), "kneeR": -60.0}, k3)
		k4 = M.arm(M.arm(k4, "R", -20, 85, 20, 85), "L", -60, 10, 140, -60)
		k4 = M.palm(k4, "R", Vector3(.15, 1, 0), Vector3(1, 0, 0))
		vars["4_hit"] = k4
		# 5: follow-through. Still turning, the right leg flung out straight and high, the body leaning
		# away from it, the arms thrown wide.
		var k5 := M.pose({"hip": Vector3(.38, .84, -.06), "pelvis": Vector3(0, -140, 30), "waist": Vector3(0, -150, 35), "chest": Vector3(0, -160, 40), "head": Vector3(0, -130, 10),
			"toeL": Vector3(0, -130, 0), "kneeL": -135.0, "straight": .6,
			"footR": Vector3(.9, .95, -.45), "toeR": Vector3(-30, -70, 0), "kneeR": -140.0}, k4)
		k5 = M.arm(M.arm(k5, "R", 30, 100, -30, 100), "L", 20, 60, -20, 60)
		vars["5_kick_out"] = k5
		# 6: round again; the right foot lands just behind the left at the stance's spacing.
		var fr: Vector3 = FL + (st.footR - st.footL)
		var k6 := M.pose({"hip": Vector3(.3 + .06, .74, 0), "pelvis": Vector3(12, -290, 0), "waist": Vector3(15, -300, 0), "chest": Vector3(20, -305, 0), "head": Vector3(0, -330, 0),
			"toeL": Vector3(0, -300, 0), "kneeL": -310.0, "straight": .2,
			"footR": fr, "toeR": Vector3(0, -330, 0), "kneeR": -330.0}, k5)
		k6 = M.arm(M.arm(k6, "R", 25, 35, -15, 20), "L", 15, 30, -10, 20)
		vars["6_land_behind"] = k6
		# 7: the stance again, S forward, yaws 360 lower.
		var k7 := st.duplicate()
		for key in ["hip", "footL", "footR", "handL", "handR"]:
			k7[key] = st[key] + Vector3(S, 0, 0)
		for key in ["pelvis", "waist", "chest", "head", "toeL", "toeR"]:
			k7[key] = st[key] - Vector3(0, 360, 0)
		k7.kneeL = st.kneeL - 360.0
		k7.kneeR = st.kneeR - 360.0
		vars["7_stance_fwd"] = k7
		for name_: String in vars:
			if args.size() > 2 and args[2] == "k1" and not name_.begins_with("1"):
				continue
			body.apply_pose(vars[name_])
			body.reset_hair()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join("var_%s.png" % name_))
		get_tree().quit()
		return
	if args.size() > 1 and args[1] == "6LP":
		# Only 6LP: idle for 10, the move's 29 frames (m00..m28), idle for 10.
		for i in 49:
			var f := i - 10
			var pose := MannequinMotions.attack(Sk.Cmd.FORWARD_LIGHT, f) if f >= 0 and f < 29 else MannequinMotions.idle(i / 60.0)
			body.apply_pose(pose)
			body.step_hair()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join(("m%02d.png" % f) if f >= 0 and f < 29 else ("i%02d.png" % i)))
		get_tree().quit()
		return
	for i in 80:
		var f := i - 20
		var pose := MannequinMotions.attack(Sk.Cmd.HEAVY, f) if f >= 0 and f < 40 else MannequinMotions.idle(i / 60.0)
		body.apply_pose(pose)
		body.step_hair()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("f%02d.png" % i))
	cam.size = 1120.0 / 400.0
	cam.position = Vector3(60.0 / 400.0, 1.4 - 100.0 / 400.0, 10)
	var bs := MannequinMotions.keys_backstep(10, 15)
	var poses := {"groundDash0": MannequinMotions.dash(0), "airDash0": MannequinMotions.air_dash(0), "jump0": MannequinMotions.jump(9), "jump1": MannequinMotions.jump(-9),
		"backstep0": bs[0][1], "backstep2": bs[1][1], "backstep4": bs[2][1], "backstep8": bs[3][1], "crouch0": MannequinMotions.crouch(),
		"guard": MannequinMotions.guard_stand(), "5Hit": MannequinMotions.hit(), "2Guard": MannequinMotions.crouch_guard(), "2Hit": MannequinMotions.crouch_hit(),
		"backwardWalk0": _walk(MannequinMotions.WALK_BACK, 0.0), "backwardWalk1": _walk(MannequinMotions.WALK_BACK, .5),
		"forwardWalk0": _walk(MannequinMotions.WALK, 0.0), "forwardWalk1": _walk(MannequinMotions.WALK, .25), "forwardWalk2": _walk(MannequinMotions.WALK, .5), "forwardWalk3": _walk(MannequinMotions.WALK, .75)}
	for name_: String in poses:
		body.apply_pose(poses[name_])
		body.reset_hair()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("pose_%s.png" % name_))
	# Both walks at the real speed (3.5 m/s), 45 frames each.
	for back in 2:
		for i in range(-60, 45):
			var walked := i * 3.5 / 60.0
			body.apply_pose(MannequinMotions.walk(walked, MannequinMotions.WALK_BACK if back else MannequinMotions.WALK))
			if i == -60:
				body.reset_hair()
			body.step_hair(Vector3(-3.5 / 60.0 if back else 3.5 / 60.0, 0, 0))
			if i < 0:
				continue
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join("walk%d_%02d.png" % [back, i]))
	get_tree().quit()

## MannequinMotions.arm / arm_at, printing the resulting joint angles. Used by the trial poses.
static func _arm_cf(p: Dictionary, side: String, h: Vector3, pole: Vector3) -> Dictionary:
	return _print_arm(MannequinMotions.arm_at(p, side, h, pole), side)

static func _arm_ang(p: Dictionary, side: String, ext: float, abd: float, fp: float, fo: float) -> Dictionary:
	return _print_arm(MannequinMotions.arm(p, side, ext, abd, fp, fo), side)

static func _print_arm(q: Dictionary, side: String) -> Dictionary:
	var z := 1.0 if side == "R" else -1.0
	var sh := MannequinMotions.shoulder(q, side)
	var chest := Mannequin.turn(q.chest.x, q.chest.y, q.chest.z)
	var arm: Array = Mannequin.solve(sh, q["hand" + side], Mannequin.UPPER_ARM, Mannequin.FOREARM, q["elbow" + side], q.straight)
	var ua: Vector3 = (chest.inverse() * (arm[0] - sh)).normalized()
	var fa: Vector3 = (chest.inverse() * (arm[1] - arm[0])).normalized()
	print("%s ext %.0f abd %.0f bend %.0f" % [side, -rad_to_deg(atan2(ua.x, -ua.y)), rad_to_deg(atan2(ua.z * z, -ua.y)), rad_to_deg(acos(clampf(ua.dot(fa), -1, 1)))])
	return q

## The walk at a given point of its cycle (0 = the right foot lands).
func _walk(gait: Dictionary, phase: float) -> Dictionary:
	return MannequinMotions.walk((phase - gait.start) * gait.cycle, gait)
