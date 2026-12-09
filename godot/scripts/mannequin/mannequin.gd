class_name Mannequin
extends Node3D
## Placeholder 3D body made of spheres, cylinders and extruded shapes (no model files).
## Character space: +X = forward, +Y = up, +Z = the right side (toward the camera), meters.
## apply_pose() takes one pose (see MannequinMotions) and solves elbows and knees with IK.

const THIGH := 0.36
const SHIN := 0.34
const UPPER_ARM := 0.21
const FOREARM := 0.205
const SPINE := 0.18      # hip -> waist
const CHEST := 0.23      # waist -> shoulders
const SHOULDER := 0.112   # half the distance between the shoulder joints
const HAIR_NODES := 6
const HAIR_SEGMENT := 0.062

const NAVY := Color(.09, .2, .4)
const WHITE := Color(.95, .95, .97)
const BEIGE := Color(.9, .85, .8)
const BLACK := Color(.14, .13, .15)
const CYAN := Color(.2, .88, .96)
const SKIN := Color(.82, .93, .97)
const HAIR := Color(.93, .97, 1.0)
const RED := Color(.85, .12, .25)

const BODY_SHADER := "shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 top : source_color;
uniform vec3 bottom : source_color;
uniform float split = 0.0;
uniform float soft = 0.05;
varying float h;
void vertex() { h = VERTEX.y; }
void fragment() {
	vec3 c = mix(bottom, top, smoothstep(split - soft, split + soft, h));
	float lit = dot(normalize(NORMAL), normalize(vec3(0.35, 0.8, 0.55)));
	ALBEDO = c * mix(vec3(0.66, 0.68, 0.8), vec3(1.0), smoothstep(-0.06, 0.02, lit));
}"
const OUTLINE_SHADER := "shader_type spatial;
render_mode unshaded, cull_front;
uniform float width = 0.005;
void vertex() {
	// Extruded shapes carry a rounded normal in COLOR so the outline has no gaps at edges.
	vec3 n = COLOR.r + COLOR.g + COLOR.b > 2.99 ? NORMAL : COLOR.rgb * 2.0 - 1.0;
	VERTEX += normalize(n) * width;
}
void fragment() { ALBEDO = vec3(0.03, 0.03, 0.05); }"

static var _body_shader: Shader
static var _outline: ShaderMaterial

var _parts := {}        # name -> Node3D
var _hair: Array = []   # [{mesh, points, previous, anchor}]
var _hair_ready := false

func _init() -> void:
	if _body_shader == null:
		_body_shader = Shader.new()
		_body_shader.code = BODY_SHADER
		var s := Shader.new()
		s.code = OUTLINE_SHADER
		_outline = ShaderMaterial.new()
		_outline.shader = s
	_build()

# ---------------------------------------------------------------- building
static func _material(top: Color, bottom := Color(-1, 0, 0), split := 0.0, soft := 0.05) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _body_shader
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("bottom", top if bottom.r < 0 else bottom)
	m.set_shader_parameter("split", split)
	m.set_shader_parameter("soft", soft)
	m.next_pass = _outline
	return m

func _group(name_: String) -> Node3D:
	var n := Node3D.new()
	n.name = name_
	add_child(n)
	_parts[name_] = n
	return n

static func _add(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO, scale_ := Vector3.ONE, rotation_ := Vector3.ZERO) -> void:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = material
	i.position = at
	i.scale = scale_
	i.rotation_degrees = rotation_
	parent.add_child(i)

static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m

## Tapered limb along +Y, from y = 0 (radius a) to y = length (radius b).
static func _limb(parent: Node3D, a: float, b: float, length: float, material: Material, from := 0.0) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = a
	m.top_radius = b
	m.height = length
	_add(parent, m, material, Vector3(0, from + length * 0.5, 0))

static func _extrude(points: PackedVector2Array, half: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(points)
	var area := 0.0
	for i in points.size():
		area += points[i].cross(points[(i + 1) % points.size()])
	var edges: Array = []   # outward normal of the edge i -> i + 1
	for i in points.size():
		var e := (points[(i + 1) % points.size()] - points[i]).normalized()
		edges.append(Vector2(e.y, -e.x) * signf(area))
	var corners: Array = []
	for i in points.size():
		corners.append((edges[i] + edges[i - 1]).normalized())
	for side in [1.0, -1.0]:
		for t in range(0, tris.size(), 3):
			var v: Array = []
			for k in 3:
				v.append(_corner(points, corners, tris[t + k], half * side))
			_triangle(st, v[0], v[1], v[2], Vector3(0, 0, side))
	for i in points.size():
		var j := (i + 1) % points.size()
		var n3 := Vector3(edges[i].x, edges[i].y, 0)
		var a := _corner(points, corners, i, half)
		var b := _corner(points, corners, j, half)
		var c := _corner(points, corners, j, -half)
		var d := _corner(points, corners, i, -half)
		_triangle(st, a, b, c, n3)
		_triangle(st, a, c, d, n3)
	return st.commit()

## [position, rounded outline normal]
static func _corner(points: PackedVector2Array, corners: Array, i: int, z: float) -> Array:
	return [Vector3(points[i].x, points[i].y, z), Vector3(corners[i].x, corners[i].y, signf(z)).normalized()]

## Godot front faces are clockwise; order the corners from the wanted normal.
static func _triangle(st: SurfaceTool, a: Array, b: Array, c: Array, n: Vector3) -> void:
	var order := [a, b, c] if (b[0] - a[0]).cross(c[0] - a[0]).dot(n) < 0 else [a, c, b]
	for v in order:
		st.set_normal(n)
		st.set_color(Color(v[1].x * .5 + .5, v[1].y * .5 + .5, v[1].z * .5 + .5))
		st.add_vertex(v[0])

func _build() -> void:
	var white := _material(WHITE)
	var navy := _material(NAVY)
	var black := _material(BLACK)
	var cyan := _material(CYAN)
	var skin := _material(SKIN)
	var hair := _material(HAIR)

	var pelvis := _group("pelvis")
	_add(pelvis, _sphere(0.1), black, Vector3(0, -0.01, 0), Vector3(1.0, .85, 1.25))
	_add(pelvis, _sphere(0.085), white, Vector3(-0.03, 0.04, 0), Vector3(1.1, .7, 1.5))
	var waist := _group("waist")
	_limb(waist, 0.06, 0.056, SPINE, navy)
	# Dark front line and collar stone, as on the sprites: they show which way the body faces.
	_add(waist, _sphere(0.05), black, Vector3(0.026, 0.09, 0), Vector3(.75, 2.0, .45))
	var chest := _group("chest")
	# Flat chest: the character's gender is deliberately unknown.
	_add(chest, _sphere(0.1), navy, Vector3(0, 0.06, 0), Vector3(.66, 1.0, .88))
	_add(chest, _sphere(0.1), white, Vector3(0, 0.145, 0), Vector3(.7, .85, 1.05))
	_add(chest, _sphere(0.05), black, Vector3(0.037, 0.035, 0), Vector3(.78, 1.7, .45))
	_add(chest, _sphere(0.05), black, Vector3(0.035, 0.165, 0), Vector3(.8, .5, .9))
	_add(chest, _sphere(0.014), cyan, Vector3(0.076, 0.17, 0))
	_limb(chest, 0.035, 0.03, 0.1, black, CHEST)

	var head := _group("head")  # origin = head center
	_add(head, _sphere(0.086), skin, Vector3(0.014, 0, 0), Vector3(1, 1.12, .92))
	_add(head, _sphere(0.097), hair, Vector3(-0.02, 0.016, 0), Vector3(1, 1.1, 1.0))
	_add(head, _sphere(0.101), navy, Vector3(-0.02, 0.05, 0), Vector3(1.0, .85, 1.0))
	for z in [-1.0, 1.0]:
		_add(head, _sphere(0.02), _material(RED), Vector3(0.085, 0.0, 0.038 * z), Vector3(.5, 1.25, .8))
		_add(head, _extrude(PackedVector2Array([Vector2(.06, .09), Vector2(.112, .05), Vector2(.085, -.02), Vector2(.05, .02), Vector2(.03, -.09), Vector2(-.02, -.12), Vector2(-.03, .06)]), 0.008), hair, Vector3(-.004, 0, 0.079 * z), Vector3(.9, .9, .9))
		var bun := Vector3(-0.1, 0.112, 0.125 * z)
		_add(head, _sphere(0.112), _material(NAVY, WHITE, 0.01, 0.01), bun, Vector3.ONE, Vector3(20 * z, 0, 28))
		_add(head, _sphere(0.024), cyan, bun + Vector3(.046, .031, .097 * z), Vector3(1, 1, .35))

	for side in ["R", "L"]:
		var z := 1.0 if side == "R" else -1.0
		var upper := _group("upper_arm" + side)
		_add(upper, _sphere(0.05), white)
		_limb(upper, 0.034, 0.031, UPPER_ARM, white)
		var fore := _group("forearm" + side)
		_add(fore, _sphere(0.036), black)
		_limb(fore, 0.041, 0.032, FOREARM, _material(WHITE, NAVY, -0.02, 0.01))
		_add(fore, _sphere(0.02), cyan, Vector3(0, FOREARM - .03, .032 * z), Vector3(1, 1, .5))
		var hand := _group("hand" + side)  # +Y = fingers, +X = palm
		_add(hand, _sphere(0.038), white)
		_add(hand, _extrude(PackedVector2Array([Vector2(-.018, .02), Vector2(.018, .02), Vector2(.02, .09), Vector2(.012, .165), Vector2(-.006, .165), Vector2(-.018, .09)]), 0.036), black)
		_add(hand, _extrude(PackedVector2Array([Vector2(0, .03), Vector2(.03, .05), Vector2(.045, .1), Vector2(.03, .105), Vector2(.0, .07)]), 0.011), black, Vector3(0, 0, -.034 * z))
		var thigh := _group("thigh" + side)  # +Y = toward the knee
		_limb(thigh, 0.08, 0.052, THIGH, white)
		_limb(thigh, 0.07, 0.061, 0.07, black, THIGH - 0.12)
		var ball := _group("ball" + side)
		_add(ball, _sphere(0.14), _material(NAVY, BEIGE, -0.02, 0.07), Vector3.ZERO, Vector3(1, 1, .8))
		_add(ball, _sphere(0.034), cyan, Vector3(-.03, -.045, .101 * z), Vector3(1, 1, .4))
		_add(ball, _extrude(PackedVector2Array([Vector2(.085, .1), Vector2(.1, .1), Vector2(.12, .03), Vector2(.11, -.04), Vector2(.09, -.09), Vector2(.075, -.09), Vector2(.095, -.04), Vector2(.105, .03)]), 0.012), cyan, Vector3(-.004, 0, .064 * z), Vector3(.9, .9, 1))
		var shin := _group("shin" + side)
		_add(shin, _sphere(0.058), navy)
		_limb(shin, 0.058, 0.062, 0.05, white, 0.0)
		_limb(shin, 0.058, 0.038, SHIN - .07, _material(CYAN, NAVY, .07, .04), 0.05)
		_limb(shin, 0.048, 0.044, 0.05, white, SHIN - 0.05)
		var foot := _group("foot" + side)  # origin = ankle; the sole is 0.16 below
		_add(foot, _extrude(PackedVector2Array([Vector2(-.055, .02), Vector2(-.085, -.05), Vector2(-.072, -.16), Vector2(-.025, -.16), Vector2(-.015, -.085), Vector2(.03, -.125), Vector2(.07, -.16), Vector2(.17, -.16), Vector2(.215, -.148), Vector2(.2, -.125), Vector2(.11, -.07), Vector2(.05, .02)]), 0.04), white, Vector3(-.004, 0, 0), Vector3(.85, 1, .88))

	for spec in [Vector3(-.11, .03, .135), Vector3(-.065, .015, .118), Vector3(-.11, .03, -.135), Vector3(-.065, .015, -.118)]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = m
		add_child(mesh)
		_hair.append({"mesh": mesh, "anchor": spec, "points": [], "previous": []})

# ---------------------------------------------------------------- posing
## Rotation for pitch (lean forward +), yaw (turn toward the camera +), roll (degrees).
static func turn(pitch: float, yaw := 0.0, roll := 0.0) -> Basis:
	return Basis(Vector3.UP, -deg_to_rad(yaw)) * Basis(Vector3.BACK, -deg_to_rad(pitch)) * Basis(Vector3.RIGHT, deg_to_rad(roll))

## Basis whose Y axis points along d; X stays as close as possible to `front`.
static func along(d: Vector3, front: Vector3) -> Basis:
	var y := d.normalized()
	var z := front.cross(y)
	if z.length() < 0.001:
		z = Vector3.BACK
	z = z.normalized()
	return Basis(y.cross(z), y, z)

## Two-bone IK. Returns [middle, end, stretch]; limbs stretch when the target is too far.
## straight = 1: they also shorten by up to 9 % so that the joint does not bend.
static func solve(a: Vector3, target: Vector3, l1: float, l2: float, pole: Vector3, straight := 0.0) -> Array:
	var d := target - a
	var dist := maxf(d.length(), 0.001)
	var dir := d / dist
	var fit := dist / ((l1 + l2) * 0.999)
	var stretch := maxf(lerpf(1.0, 0.91, straight), fit)
	l1 *= stretch
	l2 *= stretch
	dist = maxf(dist, absf(l1 - l2) + 0.001)
	var x := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var bend := pole - dir * pole.dot(dir)
	bend = bend.normalized() if bend.length() > 0.001 else Vector3.UP
	return [a + dir * x + bend * sqrt(maxf(0.0, l1 * l1 - x * x)), a + dir * dist, stretch]

func _place(name_: String, at: Vector3, b: Basis, stretch := 1.0) -> void:
	var n: Node3D = _parts[name_]
	n.transform = Transform3D(b * Basis.from_scale(Vector3(1, stretch, 1)), at)

func apply_pose(p: Dictionary) -> void:
	var hip: Vector3 = p.hip
	var pelvis := turn(p.pelvis.x, p.pelvis.y, p.pelvis.z)
	var waist := turn(p.waist.x, p.waist.y, p.waist.z)
	var chest := turn(p.chest.x, p.chest.y, p.chest.z)
	var head := turn(p.head.x, p.head.y, p.head.z)
	var long: float = p.spine
	_place("pelvis", hip, pelvis)
	_place("waist", hip, waist, long)
	var ribs := hip + waist.y * SPINE * long
	_place("chest", ribs, chest, long)
	var neck := ribs + chest.y * CHEST * long
	var skull := neck + chest.y * 0.045 + head.y * 0.082
	_place("head", skull, head)
	for side in ["R", "L"]:
		var z := 1.0 if side == "R" else -1.0
		var shoulder := ribs + chest * Vector3(-0.035 * p.open, CHEST * long - 0.04 + p["shrug" + side], SHOULDER * z)
		var arm := solve(shoulder, p["hand" + side], UPPER_ARM, FOREARM, p["elbow" + side], p.straight)
		_place("upper_arm" + side, shoulder, along(arm[0] - shoulder, chest.x), arm[2])
		_place("forearm" + side, arm[0], along(arm[1] - arm[0], chest.x), arm[2])
		var palm: Vector3 = p["palm" + side]
		var grip: float = p["grip" + side]  # 1 = fist (short, thick fingers)
		_parts["hand" + side].transform = Transform3D(turn(palm.x, palm.y, palm.z) * Basis.from_scale(Vector3(1 + grip, 1 - .5 * grip, 1)), arm[1])
		var socket := hip + pelvis * Vector3(0, -0.02, 0.085 * z)
		var foot: Vector3 = p["foot" + side]
		var toe: Vector3 = p["toe" + side]
		var knee: Vector3 = turn(0, p["knee" + side]).x
		var leg := solve(socket, foot, THIGH, SHIN, knee, p.straight)
		var thigh_basis := along(leg[0] - socket, knee)
		_place("thigh" + side, socket, thigh_basis, leg[2])
		_place("ball" + side, socket + (leg[0] - socket).normalized() * 0.09 + pelvis * Vector3(-0.05, 0, 0.085 * z), pelvis)
		_place("shin" + side, leg[0], along(leg[1] - leg[0], knee), leg[2])
		_place("foot" + side, leg[1], turn(toe.x, toe.y, toe.z))

	# Whole-body spin around the vertical axis through the hip (backstep).
	var spin: float = p.spin
	if absf(spin) > 0.01:
		var around := Transform3D(turn(0, spin), Vector3.ZERO)
		var pivot := Vector3(hip.x, 0, hip.z)
		for n: Node3D in _parts.values():
			n.transform = Transform3D(Basis.IDENTITY, pivot) * around * Transform3D(Basis.IDENTITY, -pivot) * n.transform

# ---------------------------------------------------------------- hair ribbons
## One 60 Hz step. `moved` = how far the whole body moved this step, in character space.
func step_hair(moved := Vector3.ZERO) -> void:
	var head: Transform3D = _parts.head.transform
	# At walking speed the air mostly moves along, so the hair hangs; from dash speed it streams.
	var calm := Vector3(moved.x * .14 * .75 * (1.0 - smoothstep(.06, .1, absf(moved.x))), 0, 0)
	for h in _hair:
		var root: Vector3 = head * (h.anchor as Vector3)
		if not _hair_ready:
			h.points = []
			for i in HAIR_NODES:
				h.points.append(root + Vector3(-0.02, -1, 0) * HAIR_SEGMENT * i)
			h.previous = h.points.duplicate()
		var pts: Array = h.points
		var prev: Array = h.previous
		for i in range(1, HAIR_NODES):
			var now: Vector3 = pts[i] - moved
			var velocity: Vector3 = (now - (prev[i] - moved)) * 0.86
			prev[i] = now
			pts[i] = now + velocity.limit_length(0.12) + calm + Vector3(-0.0016, -0.0045, 0)
		for _n in 8:
			pts[0] = root
			for i in range(1, HAIR_NODES):
				var d: Vector3 = pts[i] - pts[i - 1]
				var fix := d.normalized() * (d.length() - HAIR_SEGMENT)
				if i == 1:
					pts[i] -= fix
				else:
					pts[i - 1] += fix * 0.5
					pts[i] -= fix * 0.5
		pts[0] = root
		prev[0] = root
	_hair_ready = true
	_draw_hair()

func reset_hair() -> void:
	_hair_ready = false
	for _i in 60:
		step_hair()

func _draw_hair() -> void:
	for h in _hair:
		var im: ImmediateMesh = h.mesh.mesh
		im.clear_surfaces()
		var pts: Array = h.points
		for layer in 2:
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in HAIR_NODES:
				var a: Vector3 = pts[maxi(0, i - 1)]
				var b: Vector3 = pts[mini(HAIR_NODES - 1, i + 1)]
				var t := (b - a).normalized()
				var side := Vector3(-t.y, t.x, 0).normalized()
				var u := float(i) / (HAIR_NODES - 1)
				var w: float = 0.009 + 0.023 * sin(minf(u * 1.35, 1.0) * PI * 0.5) if u < 0.75 else 0.032 * (1.0 - u) / 0.25
				var at: Vector3 = pts[i]
				if layer == 0:
					w += 0.005
					at.z -= 0.004
					if i == HAIR_NODES - 1:
						at += t * 0.008
				var color := Color(.03, .03, .05) if layer == 0 else HAIR.lerp(CYAN, smoothstep(0.5, 1.0, u))
				im.surface_set_color(color)
				im.surface_add_vertex(at + side * w)
				im.surface_set_color(color)
				im.surface_add_vertex(at - side * w)
			im.surface_end()
