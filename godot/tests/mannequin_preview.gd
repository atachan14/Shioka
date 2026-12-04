extends Node
## Windowed helper (not headless): renders the 3D mannequin's 5HP, one PNG per frame, and one
## PNG per action pose (pose_*.png, 400 px per meter, root 500 px from the left). Run:
##   Godot_v4.7.2-stable_win64_console.exe --path godot res://tests/mannequin_preview.tscn -- <out_dir>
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
		"forwardWalk0": MannequinMotions.walk(.5, .42, .09, 4, 26), "forwardWalk1": MannequinMotions.walk(.75, .42, .09, 4, 26), "backwardWalk0": MannequinMotions.walk(0, .48, .05, -2, 72)}
	for name_: String in poses:
		body.apply_pose(poses[name_])
		body.reset_hair()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out.path_join("pose_%s.png" % name_))
	get_tree().quit()
