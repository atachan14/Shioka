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
		vars["z_hit"] = M._6lp_impact()
		for name_: String in vars:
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

## Sets a hand target and elbow pole given in the pose's own chest frame (relative to the shoulder;
## x forward, y up, z outward on either side) and prints the joint angles. Used by the trial poses.
static func _arm_cf(p: Dictionary, side: String, h: Vector3, pole: Vector3, name_ := "") -> Dictionary:
	var z := 1.0 if side == "R" else -1.0
	var waist := Mannequin.turn(p.waist.x, p.waist.y, p.waist.z)
	var chest := Mannequin.turn(p.chest.x, p.chest.y, p.chest.z)
	var ribs: Vector3 = p.hip + waist.y * Mannequin.SPINE * p.spine
	var sh: Vector3 = ribs + chest * Vector3(-0.035 * p.open, Mannequin.CHEST * p.spine - 0.04 + p["shrug" + side], Mannequin.SHOULDER * z)
	var q := p.duplicate()
	q["hand" + side] = sh + chest * Vector3(h.x, h.y, h.z * z)
	q["elbow" + side] = chest * Vector3(pole.x, pole.y, pole.z * z)
	var arm: Array = Mannequin.solve(sh, q["hand" + side], Mannequin.UPPER_ARM, Mannequin.FOREARM, q["elbow" + side], p.straight)
	var inv := chest.inverse()
	var ua: Vector3 = (inv * (arm[0] - sh)).normalized()
	var fa: Vector3 = (inv * (arm[1] - arm[0])).normalized()
	print("%s %s ext %.0f abd %.0f bend %.0f" % [name_, side, -rad_to_deg(atan2(ua.x, -ua.y)), rad_to_deg(atan2(ua.z * z, -ua.y)), rad_to_deg(acos(clampf(ua.dot(fa), -1, 1)))])
	return q

## The same from angles: the upper arm's extension (+ back) and abduction (+ out), the forearm's
## pitch from hanging (+ forward) and its outward angle, all in degrees in the chest frame. The hand
## follows the forearm, relaxed, palm toward the body.
static func _arm_ang(p: Dictionary, side: String, ext: float, abd: float, fp: float, fo: float) -> Dictionary:
	var e := deg_to_rad(ext); var a := deg_to_rad(abd); var f := deg_to_rad(fp); var o := deg_to_rad(fo)
	var ua := Vector3(-sin(e), -cos(e) * cos(a), cos(e) * sin(a)).normalized()
	var fa := Vector3(sin(f), -cos(f) * cos(o), cos(f) * sin(o)).normalized()
	var el := ua * Mannequin.UPPER_ARM
	var h := el + fa * Mannequin.FOREARM
	var d := h.normalized()
	var q := _arm_cf(p, side, h, (el - d * el.dot(d)).normalized(), "%s/%s/%s/%s" % [ext, abd, fp, fo])
	var z := 1.0 if side == "R" else -1.0
	var chest := Mannequin.turn(p.chest.x, p.chest.y, p.chest.z)
	var fingers: Vector3 = chest * Vector3(fa.x + .15, fa.y, fa.z * z)
	var b := Mannequin.along(fingers, chest * Vector3(0, 0, -z))
	var eu := b.get_euler(EULER_ORDER_YZX)
	q["palm" + side] = Vector3(-rad_to_deg(eu.z), -rad_to_deg(eu.y), rad_to_deg(eu.x))
	return q

## The walk at a given point of its cycle (0 = the right foot lands).
func _walk(gait: Dictionary, phase: float) -> Dictionary:
	return MannequinMotions.walk((phase - gait.start) * gait.cycle, gait)
