extends Node
## Windowed helper (not headless): plays the same short script in Training with the 2D sprites
## or the 3D mannequins and saves every frame. Run with --fixed-fps 60 so 1 frame = 1 tick:
##   Godot_v4.7.2-stable_win64_console.exe --path godot --fixed-fps 60 res://tests/mannequin_ingame.tscn -- <out_dir> <2d|3d>

var out := ""
var tick := 0
var scene

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	scene = load("res://scenes/training.tscn").instantiate()
	add_child(scene)
	scene.set_mannequin_view(args[1] == "3d")

func _physics_process(_delta: float) -> void:
	tick += 1
	var m: Match = scene.match_
	match tick:
		10:
			m.player.body.position.x = -0.45
			m.dummy_fighter.body.position.x = 0.45
		60: m.player.input_buffer.push(Sk.Cmd.HEAVY)
		150: m.player.input_buffer.push(Sk.Cmd.JUMP)
		230: m.dummy_fighter.input_buffer.push(Sk.Cmd.HEAVY)

func _process(_delta: float) -> void:
	if tick < 50:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("g%03d.png" % tick))
	if tick >= 300:
		get_tree().quit()
