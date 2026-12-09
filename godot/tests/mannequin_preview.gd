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
		# Earlier trials (hit stances and feet) are in the git history of this file.
		var M := MannequinMotions
		var load := M.pose({"hip": Vector3(-.14, .8, .02), "pelvis": Vector3(0, 84, 0), "waist": Vector3(-2, 88, 0), "chest": Vector3(-4, 90, 0), "head": Vector3(6, 4, 0),
			"handL": Vector3(.12, 1.18, .04), "elbowL": Vector3(0, -1, -.3), "palmL": Vector3(10, 0, 0), "handR": Vector3(-.22, .86, .06),
			"footL": Vector3(.1, .3, -.02), "toeL": Vector3(10, 75, 0), "kneeL": 80.0,
			"footR": Vector3(-.3, .16, .04), "toeR": Vector3(0, 100, 0), "kneeR": 85.0, "straight": 0.0}, M._6lp_impact())
		var twist := {"pelvis": Vector3(0, 92, 0), "waist": Vector3(-2, 100, 0), "chest": Vector3(-4, 108, 0), "handL": Vector3(.06, 1.17, .1)}
		var low := {"hip": Vector3(-.14, .74, .02), "footL": Vector3(.1, .36, -.02), "handL": Vector3(.12, 1.12, .04)}
		var vars := {
			"0_hit": M._6lp_impact(),
			"a_flat": load,
			"b_twist": M.pose(twist, load),
			"c_low": M.pose(low, load),
			"d_twist_low": M.pose(twist, M.pose(low, load)),
			"e_lean_back": M.pose({"hip": Vector3(-.18, .79, .02), "chest": Vector3(-14, 90, 0), "waist": Vector3(-8, 88, 0), "head": Vector3(0, 4, 0)}, load),
		}
		vars["d_twist_low"]["handL"] = Vector3(.06, 1.11, .1)
		# Twisted further in than d, with the left hand gone limp: a cat paw (curled, wrist bent down).
		var d: Dictionary = vars["d_twist_low"]
		for t in [[120, "f_twist120"], [135, "g_twist135"], [150, "h_twist150"]]:
			var th: float = deg_to_rad(t[0])
			var sh := Vector3(-.14 + .112 * sin(th), 1.2, -.112 * cos(th))
			var fwd := Vector3(cos(th), 0, sin(th))
			vars[t[1]] = M.pose({"pelvis": Vector3(0, 84 + (t[0] - 90) * .3, 0), "waist": Vector3(-2, 90 + (t[0] - 90) * .6, 0), "chest": Vector3(-4, t[0], 0),
				"handL": sh + fwd * .17 + Vector3(0, -.1, 0), "elbowL": Vector3(0, -1, 0), "palmL": Vector3(150, t[0] - 90, 0), "gripL": .6}, d)
		var g: Dictionary = vars["g_twist135"]
		var th := deg_to_rad(135.0)
		var sh := Vector3(-.14 + .112 * sin(th), 1.2, -.112 * cos(th))
		var fwd := Vector3(cos(th), 0, sin(th))
		var side := Vector3(sin(th), 0, -cos(th))
		vars["i_arm_elbow_out"] = M.pose({"handL": sh + fwd * .14 + Vector3(0, .02, 0), "elbowL": side + Vector3(0, -.3, 0)}, g)
		vars["j_arm_low"] = M.pose({"handL": sh + fwd * .16 + Vector3(0, -.24, 0), "elbowL": side * .3 + Vector3(0, -1, 0), "open": -.5}, g)
		vars["k_arm_elbow_back"] = M.pose({"handL": sh + fwd * .02 + Vector3(0, -.2, 0), "elbowL": -fwd + Vector3(0, -.3, 0)}, g)
		vars["l_arm_shrug"] = M.pose({"handL": sh + fwd * .12 + Vector3(0, -.04, 0), "elbowL": side * .5 + Vector3(0, -1, 0), "open": -1.0}, g)
		# No twist and no "wind-up" feel: the frame between the stance and the hit, the weight on the
		# back leg, the left foot up and turned in a little, the left arm on its way out (four ideas).
		var pre := M.pose({"chest": Vector3(0, 90, 0), "waist": Vector3(0, 88, 0), "toeL": Vector3(10, 100, 0), "kneeL": 105.0, "gripL": 0.0}, vars["c_low"])
		vars["m_stance"] = M.idle(0.0)
		vars["n_arm_underhand"] = M.pose({"handL": Vector3(.06, .95, .08), "elbowL": Vector3(0, -1, -.5), "palmL": Vector3(170, 0, 0)}, pre)
		vars["o_arm_chamber"] = M.pose({"handL": Vector3(-.02, 1.03, .1), "elbowL": Vector3(-1, -.3, 0), "palmL": Vector3(10, 0, 0)}, pre)
		vars["p_arm_still_behind"] = M.pose({"handL": Vector3(-.06, .97, -.14), "elbowL": Vector3(0, -1, -.5), "palmL": Vector3(190, 20, 0),
			"handR": Vector3(-.22, .96, -.12), "elbowR": Vector3(0, -1, .5), "palmR": Vector3(190, 20, 0)}, pre)
		vars["q_arm_low_push"] = M.pose({"handL": Vector3(.26, 1.0, .02), "elbowL": Vector3(0, -.4, -1), "palmL": Vector3(20, 0, 0)}, pre)
		vars["r_hit"] = M._6lp_impact()
		# Elbow first: from the hands-behind stance the left elbow slides out and the hand comes to the
		# hip, still low and back (the stance already is half a wind-up); the hit snaps the forearm out.
		# The feet barely lift: the front foot slides out a little, the weight stays on the back leg.
		var slide := M.pose({"hip": Vector3(-.08, .82, .02), "pelvis": Vector3(-2, 70, 0), "waist": Vector3(0, 72, 0), "chest": Vector3(2, 74, 0), "head": Vector3(6, 10, 0),
			"handR": Vector3(-.24, .92, -.04), "elbowR": Vector3(-.5, -1, .3), "palmR": Vector3(190, 60, 0),
			"footL": Vector3(.16, .18, -.03), "toeL": Vector3(4, 90, 0), "kneeL": 100.0,
			"footR": Vector3(-.24, .16, .05), "toeR": Vector3(0, 90, 0), "kneeR": 75.0, "straight": .2, "gripL": 0.0}, M.idle(0.0))
		vars["s_elbow_back"] = M.pose({"handL": Vector3(.0, .98, -.1), "elbowL": Vector3(-.3, -.4, -1), "palmL": Vector3(90, 0, 0)}, slide)
		vars["t_elbow_out"] = M.pose({"handL": Vector3(-.04, 1.0, -.12), "elbowL": Vector3(.6, -.3, -.6), "palmL": Vector3(70, 0, 0)}, slide)
		vars["u_elbow_down"] = M.pose({"handL": Vector3(.08, 1.0, -.04), "elbowL": Vector3(-.4, -1, -.2), "palmL": Vector3(40, 0, 0)}, slide)
		# Front foot unweighted instead of slid: the front knee gives a little (heel just off the floor),
		# the body tips forward under its own weight. The arm is elbow_out with the elbow eased in steps.
		var fall := M.pose({"hip": Vector3(-.03, .8, .02), "waist": Vector3(6, 72, 0), "chest": Vector3(10, 74, 0), "head": Vector3(4, 10, 0),
			"footL": Vector3(.08, .175, -.03), "toeL": Vector3(18, 90, 0), "kneeL": 100.0,
			"footR": Vector3(-.2, .16, .05), "straight": 0.0}, slide)
		var arms := [[.6, -.3, -.6, -.04, 1.0, -.12, 70], [.4, -.6, -.5, -.02, .99, -.1, 65], [.25, -.8, -.4, .0, .985, -.08, 60], [.1, -.95, -.3, .02, .98, -.06, 55]]
		for k in arms.size():
			var e: Array = arms[k]
			vars["v_ease%d" % k] = M.pose({"handL": Vector3(e[3], e[4], e[5]), "elbowL": Vector3(e[0], e[1], e[2]), "palmL": Vector3(e[6], 0, 0)}, fall)
		# Legs close to the hit: wide stance, weight ahead of the middle, the front foot just off the
		# floor. The arm only just bent (a shallow elbow, pointing out and back), at three heights.
		var wide := M.pose({"hip": Vector3(.07, .78, .01), "pelvis": Vector3(0, 78, 0), "waist": Vector3(6, 80, 0), "chest": Vector3(10, 82, 0), "head": Vector3(6, 6, 0),
			"footL": Vector3(.38, .19, -.02), "toeL": Vector3(10, 75, 0), "kneeL": 90.0,
			"footR": Vector3(-.34, .16, .04), "toeR": Vector3(0, 100, 0), "kneeR": 85.0, "straight": .2}, fall)
		vars["w_soft_1"] = M.pose({"handL": Vector3(.12, .86, -.07), "elbowL": Vector3(-.2, -.2, -1), "palmL": Vector3(110, 0, 0)}, wide)
		vars["x_soft_2"] = M.pose({"handL": Vector3(.2, .88, -.06), "elbowL": Vector3(-.1, -.3, -1), "palmL": Vector3(95, 0, 0)}, wide)
		vars["y_soft_3"] = M.pose({"handL": Vector3(.28, .92, -.05), "elbowL": Vector3(0, -.4, -1), "palmL": Vector3(80, 0, 0)}, wide)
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
