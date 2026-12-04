class_name MannequinStage
extends Node2D
## Draws the fighters as 3D mannequins into a transparent viewport that lies exactly over
## the 2D world, so boxes, floor and camera stay shared with the sprites.

const STEP := 1.0 / 60.0

var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _picture := Sprite2D.new()
var _bodies := {}    # Fighter -> {body, last, clock, rest}

func _init() -> void:
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.near = 0.1
	_camera.far = 30.0
	_viewport.add_child(_camera)
	add_child(_viewport)
	_picture.texture = _viewport.get_texture()
	add_child(_picture)

func set_active(active: bool) -> void:
	visible = active
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED

## `depth` separates the fighters front to back.
func add_fighter(f: Fighter, depth: float) -> void:
	var body := Mannequin.new()
	body.position.z = depth
	_viewport.add_child(body)
	_bodies[f] = {"body": body, "last": f.position(), "facing": f.facing, "clock": 0.0, "rest": 0.0}

## Same framing as the 2D camera: view = (center x, center y, half height) in meters.
func frame_view(view: Vector3, ppm: float) -> void:
	var window := get_window().size
	var height := clampi(window.y, 360, 2160)
	var wanted := Vector2i(roundi(height * 16.0 / 9.0), height)
	if _viewport.size != wanted:
		_viewport.size = wanted
	var world_height := 2.0 * view.z * CameraBounds.ASPECT * 9.0 / 16.0
	_camera.size = world_height
	_camera.position = Vector3(view.x, view.y, 15)
	_picture.position = Vector2(view.x * ppm, -view.y * ppm)
	var k := world_height * ppm / height
	_picture.scale = Vector2(k, k)

## Shows the 3D body for this fighter. False = no 3D motion, draw the sprite instead.
func show_fighter(f: Fighter, presented: Dictionary, delta: float) -> bool:
	var b: Dictionary = _bodies[f]
	var body: Mannequin = b.body
	b.clock += delta
	var pose := MannequinMotions.for_fighter(f, String(presented.name), b.clock)
	body.visible = not pose.is_empty()
	if pose.is_empty():
		return false
	var at := f.position()
	body.position = Vector3(at.x, at.y, body.position.z)
	body.scale = Vector3(f.facing, 1, 1)
	body.apply_pose(pose)
	var jumped: bool = at.distance_to(b.last) > 0.8 or b.facing != f.facing
	if jumped:
		body.reset_hair()
	b.rest = minf(b.rest + delta, STEP * 4)
	var steps := int(b.rest / STEP + 0.001)
	b.rest -= steps * STEP
	if steps > 0:
		var moved := Vector3((at.x - b.last.x) * f.facing, at.y - b.last.y, 0) if not jumped else Vector3.ZERO
		for _i in steps:
			body.step_hair(moved / steps)
		b.last = at
		b.facing = f.facing
	return true
