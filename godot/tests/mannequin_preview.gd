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
		# Trial hit poses for 6LP, one PNG each (var_<name>.png); not used in the game.
		var M := MannequinMotions
		var reach := M.pose({"hip": Vector3(.14, .83, 0), "waist": Vector3(6, 88, 0), "chest": Vector3(12, 90, 0), "head": Vector3(8, 4, 0),
			"handL": Vector3(.8, 1.18, .0), "handR": Vector3(-.2, .9, .06), "straight": .8}, M._6lp_impact())
		var vars := {
			"0_now": M._6lp_impact(),
			"1_straight": M.pose({"footL": Vector3(.34, .16, -.03), "footR": Vector3(-.16, .16, .05)}, reach),
			"2_low": M.pose({"hip": Vector3(.13, .74, 0), "handL": Vector3(.8, 1.1, .0), "handR": Vector3(-.2, .82, .06),
				"footL": Vector3(.38, .16, -.04), "footR": Vector3(-.2, .16, .06), "straight": 0.0}, reach),
			"3_knees_out": M.pose({"hip": Vector3(.12, .76, 0), "handL": Vector3(.8, 1.12, .0), "handR": Vector3(-.2, .84, .06),
				"footL": Vector3(.3, .16, .02), "footR": Vector3(-.14, .16, .02), "toeL": Vector3(0, 10, 0), "toeR": Vector3(0, 170, 0),
				"kneeL": 0.0, "kneeR": 180.0, "straight": 0.0}, reach),
			"4_knees_in": M.pose({"hip": Vector3(.13, .8, 0), "handL": Vector3(.8, 1.15, .0), "handR": Vector3(-.2, .87, .06),
				"footL": Vector3(.34, .16, -.02), "footR": Vector3(-.16, .16, .03), "toeL": Vector3(0, 100, 0), "toeR": Vector3(0, 80, 0),
				"kneeL": 130.0, "kneeR": 50.0, "straight": 0.0}, reach),
			# Batting footwork: the front foot closed (toe toward the camera, knee a little in, leg firm),
			# the back foot pivoted onto its toes with the knee driven in toward the front.
			"7_bat": M.pose({"footL": Vector3(.34, .16, -.02), "toeL": Vector3(0, 75, 0), "kneeL": 95.0,
				"footR": Vector3(-.16, .19, .04), "toeR": Vector3(25, 20, 0), "kneeR": 35.0, "straight": .5}, reach),
			"8_bat_more": M.pose({"hip": Vector3(.13, .8, 0), "footL": Vector3(.34, .16, -.02), "toeL": Vector3(0, 85, 0), "kneeL": 105.0,
				"footR": Vector3(-.18, .2, .05), "toeR": Vector3(35, 10, 0), "kneeR": 25.0, "straight": .3}, reach),
			"5_load_now": M._6lp_load(),
			"6_load_mild": M.pose({"hip": Vector3(-.04, .84, .02), "pelvis": Vector3(0, 60, 0), "waist": Vector3(2, 80, 0), "chest": Vector3(4, 100, 0), "head": Vector3(6, 22, 0),
				"handL": Vector3(.04, 1.1, .12), "elbowL": Vector3(-.2, -1, .4), "footL": Vector3(.06, .22, -.05), "kneeL": 50.0}, M._6lp_load()),
		}
		# Both feet flat, the front toe closed toward the camera, at several stance widths (heel to heel).
		for w in [.5, .6, .7, .8]:
			var drop: float = (w - .5) * .25
			vars["w%d" % int(w * 100)] = M.pose({"hip": Vector3(.14, .83 - drop, 0),
				"handL": Vector3(.8, 1.18 - drop * .6, .0), "handR": Vector3(-.2, .9 - drop, .06),
				"footL": Vector3(.14 + w * .4, .16, -.02), "toeL": Vector3(0, 75, 0), "kneeL": 95.0,
				"footR": Vector3(.14 - w * .6, .16, .04), "toeR": Vector3(0, 60, 0), "kneeR": 45.0, "straight": .5}, reach)
		# 80 cm, the toes turned from closed (toward the camera) out to level along the screen.
		for t in [[75, 60, "t0"], [45, 115, "t1"], [20, 160, "t2"]]:
			vars["w80_" + t[2]] = M.pose({"toeL": Vector3(0, t[0], 0), "kneeL": float(t[0]) + 15.0,
				"toeR": Vector3(0, t[1], 0), "kneeR": float(t[1]) - 15.0}, vars["w80"])
		# 80 cm, the front toe closed (t0), the back toe between t0 and t1.
		for r in [70, 80, 90, 100]:
			vars["w80_r%d" % r] = M.pose({"toeR": Vector3(0, r, 0), "kneeR": float(r) - 15.0}, vars["w80_t0"])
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

## The walk at a given point of its cycle (0 = the right foot lands).
func _walk(gait: Dictionary, phase: float) -> Dictionary:
	return MannequinMotions.walk((phase - gait.start) * gait.cycle, gait)
