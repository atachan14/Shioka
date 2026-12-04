class_name MannequinMotions
## Poses and motions of the placeholder 3D body (Mannequin). Presentation only.
## Positions are meters in character space (+X forward, +Y up, +Z right = near side).
## Body and hand rotations are Vector3(pitch, yaw, roll) in degrees:
##   pitch + = lean / point forward, yaw + = turn toward the camera.
## hand = wrist, foot = ankle (0.16 above the floor when standing), elbow = bend direction.

const BASE := {
	"hip": Vector3(-.02, .872, 0), "spine": 1.0,
	"pelvis": Vector3(-4, 32, 0), "waist": Vector3(-2, 30, 0), "chest": Vector3(6, 30, 0), "head": Vector3(0, 22, 0),
	"handR": Vector3(-.2, .93, .1), "handL": Vector3(-.06, .94, -.2),
	"elbowR": Vector3(-1, .1, .6), "elbowL": Vector3(-1, .1, -.6),
	"palmR": Vector3(190, 20, 0), "palmL": Vector3(190, 20, 0),
	"footR": Vector3(-.1, .16, .1), "footL": Vector3(.06, .16, -.08),
	"toeR": Vector3(0, 24, 0), "toeL": Vector3(0, 24, 0),
}

static func pose(changes: Dictionary, base := BASE) -> Dictionary:
	var p := base.duplicate()
	p.merge(changes, true)
	return p

static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerp(a[k], b[k], t)
	return out

# ---------------------------------------------------------------- 5HP (two-handed push)
static func _5hp_gather() -> Dictionary:
	return pose({
		"hip": Vector3(-.03, .81, 0), "pelvis": Vector3(14, 16, 0), "waist": Vector3(16, 16, 0), "chest": Vector3(24, 18, 0), "head": Vector3(6, 12, 0),
		"handR": Vector3(.06, .93, .2), "handL": Vector3(.2, .93, -.14), "elbowR": Vector3(-1, .3, .3), "elbowL": Vector3(-1, .3, -.3),
		"palmR": Vector3(20, 10, 0), "palmL": Vector3(20, 10, 0),
		"footR": Vector3(.14, .24, .1), "footL": Vector3(-.1, .16, -.08), "toeR": Vector3(12, 8, 0), "toeL": Vector3(0, 10, 0)})

static func _5hp_windup() -> Dictionary:
	return pose({
		"hip": Vector3(-.07, .81, 0), "pelvis": Vector3(34, 8, 0), "waist": Vector3(40, 10, 0), "chest": Vector3(50, 14, 0), "head": Vector3(14, 8, 0),
		"handR": Vector3(.25, .88, .24), "handL": Vector3(.38, .9, -.12), "elbowR": Vector3(-1, .5, .25), "elbowL": Vector3(-1, .5, -.25),
		"palmR": Vector3(16, 6, 0), "palmL": Vector3(16, 6, 0),
		"footR": Vector3(.29, .27, .1), "footL": Vector3(-.12, .16, -.08), "toeR": Vector3(-4, 4, 0), "toeL": Vector3(0, 6, 0)})

## The wind-up keeps sinking while it is held, so the body never freezes.
static func _5hp_windup_deep() -> Dictionary:
	return pose({
		"hip": Vector3(-.13, .785, 0), "chest": Vector3(54, 18, 0), "head": Vector3(8, 8, 0),
		"handR": Vector3(.15, .88, .24), "handL": Vector3(.29, .89, -.12),
		"footR": Vector3(.27, .3, .1), "toeR": Vector3(-12, 4, 0)}, _5hp_windup())

static func _5hp_strike() -> Dictionary:
	return pose({
		"hip": Vector3(-.06, .862, 0), "spine": 1.12, "pelvis": Vector3(66, 4, 0), "waist": Vector3(84, 4, 0), "chest": Vector3(86, 6, 0), "head": Vector3(52, 8, 0),
		"handR": Vector3(1.0, .97, .13), "handL": Vector3(.97, .94, -.13), "elbowR": Vector3(0, -.4, 1), "elbowL": Vector3(0, -.4, -1),
		"palmR": Vector3(12, 0, 0), "palmL": Vector3(12, 0, 0),
		"footR": Vector3(.24, .16, .1), "footL": Vector3(-.12, .16, -.08), "toeR": Vector3(0, 4, 0), "toeL": Vector3(0, 6, 0)})

## First active frame: longer than the strike itself (the limbs stretch).
static func _5hp_impact() -> Dictionary:
	return pose({
		"hip": Vector3(0, .82, 0), "spine": 1.2, "handR": Vector3(1.12, .96, .13), "handL": Vector3(1.09, .93, -.13),
		"palmR": Vector3(-4, 0, 0), "palmL": Vector3(-4, 0, 0)}, _5hp_strike())

static func _5hp_return() -> Dictionary:
	return pose({
		"hip": Vector3(-.04, .83, 0), "pelvis": Vector3(20, 16, 0), "waist": Vector3(24, 16, 0), "chest": Vector3(30, 18, 0), "head": Vector3(8, 14, 0),
		"handR": Vector3(.3, .96, .2), "handL": Vector3(.4, .96, -.14), "elbowR": Vector3(-.4, -.6, .6), "elbowL": Vector3(-.4, -.6, -.6),
		"palmR": Vector3(40, 10, 0), "palmL": Vector3(40, 10, 0),
		"footR": Vector3(.1, .2, .1), "footL": Vector3(-.08, .16, -.08), "toeR": Vector3(14, 14, 0), "toeL": Vector3(0, 14, 0)})

## Keys: [frame, pose, curve into this key]. Frames are the move's own frames (strike = 13).
static func keys_5hp() -> Array:
	return [
		[0.0, blend(BASE, _5hp_gather(), 0.35), "linear"],
		[2.0, _5hp_gather(), "linear"],
		[5.0, _5hp_windup(), "out"],
		[12.0, _5hp_windup_deep(), "linear"],
		[13.0, _5hp_impact(), "step"],
		[17.0, _5hp_strike(), "out"],
		[25.0, pose({"hip": Vector3(-.07, .855, 0), "chest": Vector3(83, 6, 0)}, _5hp_strike()), "linear"],
		[33.0, _5hp_return(), "smooth"],
		[40.0, BASE, "smooth"],
	]

static var _cache := {}

static func sample(keys: Array, frame: float) -> Dictionary:
	if frame <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		var k: Array = keys[i]
		if frame < k[0]:
			var t: float = (frame - keys[i - 1][0]) / (k[0] - keys[i - 1][0])
			match k[2]:
				"step": t = 0.0
				"out": t = 1.0 - pow(1.0 - t, 3.0)
				"smooth": t = t * t * (3.0 - 2.0 * t)
			return blend(keys[i - 1][1], k[1], t)
	return keys[keys.size() - 1][1]

static func attack(command: int, frame: float) -> Dictionary:
	if command != Sk.Cmd.HEAVY:
		return {}
	if not _cache.has(command):
		_cache[command] = keys_5hp()
	return sample(_cache[command], frame)

# ---------------------------------------------------------------- basic actions
static func idle(time: float) -> Dictionary:
	var b := sin(time * TAU / 2.4)
	return pose({"hip": BASE.hip + Vector3(0, -.006 + .006 * b, 0), "chest": BASE.chest + Vector3(1.5 * b, 0, 0),
		"handR": BASE.handR + Vector3(0, .008 * b, 0), "handL": BASE.handL + Vector3(0, .008 * b, 0)})

## phase: 0..1 over two steps. stride in meters, lift of the swinging foot, lean in degrees.
static func walk(phase: float, stride: float, lift: float, lean: float) -> Dictionary:
	var p := pose({"pelvis": Vector3(lean * .5, 16, 0), "waist": Vector3(lean * .8, 14, 0), "chest": Vector3(lean, 14, 0), "head": Vector3(lean * .3, 12, 0)})
	for side in ["R", "L"]:
		var ph := fposmod(phase + (0.0 if side == "R" else 0.5), 1.0)
		var z := .09 if side == "R" else -.09
		var x := 0.0
		var y := 0.0
		if ph < 0.5:
			x = lerpf(stride * .5, -stride * .5, ph * 2.0)
		else:
			var t := (ph - 0.5) * 2.0
			x = lerpf(-stride * .5, stride * .5, t * t * (3.0 - 2.0 * t))
			y = sin(t * PI) * lift
		p["foot" + side] = Vector3(x - .02, .16 + y, z)
		p["toe" + side] = Vector3(y * 180.0, 8, 0)
		var swing := -cos((ph - 0.0) * TAU) * minf(stride, .5) * .35
		p["hand" + side] = Vector3(.02 + swing, .93 + absf(swing) * .25, z * 2.4)
		p["elbow" + side] = Vector3(-1, 0, z * 4.0)
		p["palm" + side] = Vector3(150 - swing * 200.0, 0, 0)
	p.hip = Vector3(0, .815 + .012 * cos(phase * TAU * 2.0 + PI), 0)
	return p

static func crouch() -> Dictionary:
	return pose({"hip": Vector3(-.12, .47, 0), "pelvis": Vector3(20, 18, 0), "waist": Vector3(28, 18, 0), "chest": Vector3(24, 18, 0), "head": Vector3(4, 12, 0),
		"handR": Vector3(.16, .58, .22), "handL": Vector3(.24, .6, -.14), "elbowR": Vector3(-1, -.2, .5), "elbowL": Vector3(-1, -.2, -.5),
		"palmR": Vector3(60, 0, 0), "palmL": Vector3(60, 0, 0),
		"footR": Vector3(.1, .16, .11), "footL": Vector3(-.16, .19, -.09), "toeR": Vector3(0, 10, 0), "toeL": Vector3(16, 10, 0)})

static func jump(rising: bool) -> Dictionary:
	if rising:
		return pose({"hip": Vector3(0, .9, 0), "pelvis": Vector3(6, 14, 0), "waist": Vector3(4, 14, 0), "chest": Vector3(0, 14, 0), "head": Vector3(-10, 12, 0),
			"handR": Vector3(-.2, .9, .24), "handL": Vector3(-.12, .92, -.22), "footR": Vector3(.16, .42, .09), "footL": Vector3(-.1, .24, -.08), "toeR": Vector3(40, 10, 0), "toeL": Vector3(50, 10, 0)})
	return pose({"hip": Vector3(-.04, .9, 0), "pelvis": Vector3(14, 14, 0), "waist": Vector3(16, 14, 0), "chest": Vector3(18, 14, 0), "head": Vector3(16, 12, 0),
		"handR": Vector3(.08, 1.24, .34), "handL": Vector3(.14, 1.22, -.3), "elbowR": Vector3(-1, -.3, .6), "elbowL": Vector3(-1, -.3, -.6), "palmR": Vector3(40, 0, 0), "palmL": Vector3(40, 0, 0),
		"footR": Vector3(.14, .3, .09), "footL": Vector3(-.06, .36, -.08), "toeR": Vector3(16, 10, 0), "toeL": Vector3(36, 10, 0)})

static func hit() -> Dictionary:
	return pose({"hip": Vector3(-.08, .8, 0), "pelvis": Vector3(-14, 14, 0), "waist": Vector3(-20, 12, 0), "chest": Vector3(-10, 8, 0), "head": Vector3(26, 8, 0),
		"handR": Vector3(.16, .92, .22), "handL": Vector3(.22, .9, -.2), "palmR": Vector3(110, 0, 0), "palmL": Vector3(110, 0, 0),
		"footR": Vector3(.14, .16, .1), "footL": Vector3(-.2, .16, -.08)})

static func guard_stand() -> Dictionary:
	return pose({"hip": Vector3(-.08, .8, 0), "pelvis": Vector3(4, 10, 0), "waist": Vector3(8, 8, 0), "chest": Vector3(12, 6, 0), "head": Vector3(14, 6, 0),
		"handR": Vector3(.28, 1.2, .1), "handL": Vector3(.32, 1.16, -.08), "elbowR": Vector3(-.2, -1, .4), "elbowL": Vector3(-.2, -1, -.4), "palmR": Vector3(-6, 80, 0), "palmL": Vector3(-6, -80, 0),
		"footR": Vector3(.12, .16, .1), "footL": Vector3(-.2, .16, -.08)})

## Returns {} when there is no 3D motion yet (the 2D sprite is shown instead).
static func for_fighter(f: Fighter, shown: String, time: float) -> Dictionary:
	if f.phase == Sk.Phase.ATTACK and f.current_move != null:
		return attack(f.current_move.command, f.timer * 60.0)
	match shown:
		"Idle": return idle(time)
		"Crouch": return crouch()
		"JumpAscent": return jump(true)
		"JumpDescent": return jump(false)
		"StandingGuard", "Provisional 5Guard": return guard_stand()
		"Provisional 5Hit": return hit()
		"Walk": return walk(f.position().x * f.facing / .8, .4, .07, 8)
		"BackwardWalk": return walk(f.position().x * f.facing / .7, .35, .06, -2)
		"Dash": return walk(f.position().x * f.facing / 1.5, .75, .16, 30)
	return {}
