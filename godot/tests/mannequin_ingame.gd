extends Node
## Windowed helper (not headless): plays the same short script in Training with the 2D sprites
## or the 3D mannequins and saves every frame. Run with --fixed-fps 60 so 1 frame = 1 tick:
##   Godot_v4.7.2-stable_win64_console.exe --path godot --fixed-fps 60 res://tests/mannequin_ingame.tscn -- <out_dir> <2d|3d>

const FIRST := 50
const LAST := 700

class Scripted:
	extends RefCounted
	var tick := 0
	func read_input() -> InputFrame:
		tick += 1
		var i := InputFrame.new()
		if tick >= 150 and tick < 200: i.movement.x = 1.0      # walk forward
		if tick >= 215 and tick < 260: i.movement.x = -1.0     # walk back
		if tick >= 280 and tick < 320:                         # dash
			i.movement.x = 1.0
			i.dash = true
			i.dash_pressed = tick == 280
		if tick == 360:                                        # backstep
			i.movement.x = -1.0
			i.dash_pressed = true
		if tick == 410: i.commands = [Sk.Cmd.JUMP]
		if tick == 500: i.commands = [Sk.Cmd.JUMP]             # jump, air dash
		if tick >= 500 and tick < 530: i.movement.x = 1.0
		if tick == 525: i.dash_pressed = true
		if tick >= 600 and tick < 640: i.movement.y = -1.0     # crouch
		return i
	func clear() -> void:
		pass

var out := ""
var tick := 0
var scene

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	scene = load("res://scenes/training.tscn").instantiate()
	add_child(scene)
	scene.match_.player.input_source = Scripted.new()
	scene.set_mannequin_view(args[1] == "3d")

func _physics_process(_delta: float) -> void:
	tick += 1
	var m: Match = scene.match_
	match tick:
		10:
			m.player.body.position.x = -0.45
			m.dummy_fighter.body.position.x = 0.45
		60: m.player.input_buffer.push(Sk.Cmd.HEAVY)
		140:
			m.player.body.position.x = -2.5
			m.dummy_fighter.body.position.x = 2.5
		650: m.player.input_buffer.push(Sk.Cmd.HEAVY)

func _process(_delta: float) -> void:
	if tick < FIRST:
		return
	var now := tick
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join("g%03d.jpg" % now), 0.95)
	if now == 200:
		print("states: ", scene.match_.player.phase)
	if now >= LAST:
		get_tree().quit()
