class_name MannequinMotions
## Poses and motions of the placeholder 3D body (Mannequin). Presentation only.
## Positions are meters in character space (+X forward, +Y up, +Z right = near side).
## Body and hand rotations are Vector3(pitch, yaw, roll) in degrees:
##   pitch + = lean / point forward, yaw + = turn toward the camera.
## hand = wrist, foot = ankle (0.16 above the floor when standing), elbow = bend direction,
## knee = yaw the knee points to (follows toe.y unless given), spin = turns the whole body,
## grip = 1 for a fist, open = 1 for shoulders drawn back (chest out),
## shrug = how far the shoulder joint is raised (+) or dropped (-), meters along the chest,
##   straight = 1 for locked knees and elbows (the limbs shorten a little instead of bending).
## Poses were measured from the 2D sprites laid over a meter grid.

const BASE := {
	"hip": Vector3(-.02, .872, 0), "spine": 1.0,
	"pelvis": Vector3(-4, 32, 0), "waist": Vector3(-2, 30, 0), "chest": Vector3(6, 30, 0), "head": Vector3(0, 22, 0),
	"handR": Vector3(-.2, .93, .1), "handL": Vector3(-.06, .94, -.2),
	"elbowR": Vector3(-1, .1, .6), "elbowL": Vector3(-1, .1, -.6),
	"palmR": Vector3(190, 20, 0), "palmL": Vector3(190, 20, 0),
	"footR": Vector3(-.1, .16, .1), "footL": Vector3(.06, .16, -.08),
	"toeR": Vector3(0, 24, 0), "toeL": Vector3(0, 24, 0), "kneeR": 24.0, "kneeL": 24.0, "gripR": 0.0, "gripL": 0.0, "spin": 0.0, "open": 0.0, "straight": 0.0,
	"shrugR": 0.0, "shrugL": 0.0,
}

static func pose(changes: Dictionary, base := BASE) -> Dictionary:
	var p := base.duplicate()
	p.merge(changes, true)
	for side in ["R", "L"]:
		if changes.has("toe" + side) and not changes.has("knee" + side):
			p["knee" + side] = float(changes["toe" + side].y)
	return p

static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerp(a[k], b[k], t)
	return out

# ---------------------------------------------------------------- 5HP (two-handed push)
# The left foot is the axis: it never leaves its idle position. The right foot steps from
# behind it to the front.
static func _5hp_gather() -> Dictionary:
	return pose({
		"hip": Vector3(.02, .835, 0), "pelvis": Vector3(14, 20, 0), "waist": Vector3(16, 18, 0), "chest": Vector3(24, 18, 0), "head": Vector3(6, 12, 0),
		"handR": Vector3(.13, .95, .2), "handL": Vector3(.27, .95, -.14), "elbowR": Vector3(-1, .3, .3), "elbowL": Vector3(-1, .3, -.3),
		"palmR": Vector3(20, 10, 0), "palmL": Vector3(20, 10, 0),
		"footR": Vector3(.1, .25, .1), "toeR": Vector3(14, 12, 0)})

static func _5hp_windup() -> Dictionary:
	return pose({
		"hip": Vector3(.0, .815, 0), "pelvis": Vector3(34, 10, 0), "waist": Vector3(40, 10, 0), "chest": Vector3(50, 14, 0), "head": Vector3(14, 8, 0),
		"handR": Vector3(.34, .9, .24), "handL": Vector3(.47, .92, -.12), "elbowR": Vector3(-1, .5, .25), "elbowL": Vector3(-1, .5, -.25),
		"palmR": Vector3(16, 6, 0), "palmL": Vector3(16, 6, 0),
		"footR": Vector3(.34, .28, .1), "toeR": Vector3(-4, 4, 0)})

## The wind-up keeps sinking while it is held, so the body never freezes.
static func _5hp_windup_deep() -> Dictionary:
	return pose({
		"hip": Vector3(-.05, .795, 0), "chest": Vector3(54, 18, 0), "head": Vector3(8, 8, 0),
		"handR": Vector3(.23, .89, .24), "handL": Vector3(.37, .9, -.12),
		"footR": Vector3(.33, .32, .1), "toeR": Vector3(-14, 4, 0)}, _5hp_windup())

static func _5hp_strike() -> Dictionary:
	return pose({
		"hip": Vector3(.12, .842, 0), "spine": 1.12, "pelvis": Vector3(66, 4, 0), "waist": Vector3(84, 4, 0), "chest": Vector3(86, 6, 0), "head": Vector3(52, 8, 0),
		"handR": Vector3(1.12, .97, .13), "handL": Vector3(1.09, .94, -.13), "elbowR": Vector3(0, -.4, 1), "elbowL": Vector3(0, -.4, -1),
		"palmR": Vector3(12, 0, 0), "palmL": Vector3(12, 0, 0),
		"footR": Vector3(.42, .16, .1), "toeR": Vector3(0, 4, 0)})

## First active frame: longer than the strike itself (the limbs stretch).
static func _5hp_impact() -> Dictionary:
	return pose({
		"hip": Vector3(.2, .81, 0), "spine": 1.2, "handR": Vector3(1.24, .96, .13), "handL": Vector3(1.21, .93, -.13),
		"palmR": Vector3(-4, 0, 0), "palmL": Vector3(-4, 0, 0)}, _5hp_strike())

static func _5hp_return() -> Dictionary:
	return pose({
		"hip": Vector3(.04, .845, 0), "pelvis": Vector3(20, 18, 0), "waist": Vector3(24, 16, 0), "chest": Vector3(30, 18, 0), "head": Vector3(8, 14, 0),
		"handR": Vector3(.38, .97, .2), "handL": Vector3(.48, .97, -.14), "elbowR": Vector3(-.4, -.6, .6), "elbowL": Vector3(-.4, -.6, -.6),
		"palmR": Vector3(40, 10, 0), "palmL": Vector3(40, 10, 0),
		"footR": Vector3(.14, .22, .1), "toeR": Vector3(12, 14, 0)})

## Keys: [frame, pose, curve into this key]. Frames are the move's own frames (strike = 13).
static func keys_5hp() -> Array:
	return [
		[0.0, blend(idle(0.0), _5hp_gather(), 0.35), "linear"],
		[2.0, _5hp_gather(), "linear"],
		[5.0, _5hp_windup(), "out"],
		[12.0, _5hp_windup_deep(), "linear"],
		[13.0, _5hp_impact(), "step"],
		[17.0, _5hp_strike(), "out"],
		[25.0, pose({"hip": Vector3(.11, .84, 0), "chest": Vector3(83, 6, 0)}, _5hp_strike()), "linear"],
		[33.0, _5hp_return(), "smooth"],
		[40.0, idle(0.0), "smooth"],
	]

# ---------------------------------------------------------------- 6LP (one-handed palm push)
# Drawn like the sprites, as a few held key poses: two lead-in drawings, a snap to the hit
# (no in-betweens), a held push, then back to the stance. The left foot takes a half step and the
# left palm goes straight out with it (same side), fingers up. At the hit the body turns a full
# 90 degrees to face the camera; only the face looks at the opponent. The right arm hangs loosely.
## Lead-in, two held drawings. No twist and no wind-up: the left elbow slides out sideways from
## behind the back first and the hand trails; the hit snaps the forearm out. The pelvis already
## faces as at the hit, tipped forward (seat back) with the thighs turned in from the hip joints,
## and the shoulders are dropped. The front foot is off the floor; the stance, the weight and the
## arms go about halfway (1) and then most of the way (2) toward the hit.
static func _6lp_lead(feet: Dictionary, left: Array, right: Array) -> Dictionary:
	var p := pose({"pelvis": Vector3(16, 84, 0), "waist": Vector3(0, 84, 0), "chest": Vector3(13, 84, 0), "head": Vector3(2, 10, 0),
		"toeL": Vector3(15, 92, 0), "open": .3, "straight": 0.0, "gripL": .3, "shrugR": -.03, "shrugL": -.03}, idle(0.0))
	p.merge(feet, true)
	p = arm(p, "R", right[0], right[1], right[2], right[3])
	return arm(p, "L", left[0], left[1], left[2], left[3])

## Arms by joint angle (see arm()): the stance is about [22, 18, -12, -37] on both sides.
static func _6lp_lead1() -> Dictionary:
	return _6lp_lead({"hip": Vector3(.04, .81, .01), "footL": Vector3(.25, .27, -.03), "kneeL": 106.0,
		"footR": Vector3(-.22, .16, .05), "toeR": Vector3(0, 76, 0), "kneeR": 56.0}, [6, 32, -1, -22], [18, 16, -31, -24])

static func _6lp_lead2() -> Dictionary:
	return _6lp_lead({"hip": Vector3(.105, .774, .004), "footL": Vector3(.387, .218, -.024), "kneeL": 96.0,
		"footR": Vector3(-.298, .16, .044), "toeR": Vector3(0, 92, 0), "kneeR": 75.0}, [-10, 47, 10, -8], [15, 15, -50, -10])

## Held push: a wide, low stance (80 cm heel to heel), the front toe closed toward the camera
## and the back toe turned a little back; the body faces the camera and leans into the arm.
static func _6lp_strike() -> Dictionary:
	return pose({
		"hip": Vector3(.14, .755, 0), "pelvis": Vector3(2, 84, 0), "waist": Vector3(6, 88, 0), "chest": Vector3(12, 90, 0), "head": Vector3(8, 4, 0),
		"handL": Vector3(.76, 1.135, .0), "elbowL": Vector3(0, -.4, -1), "palmL": Vector3(10, 0, 0),
		"handR": Vector3(-.2, .825, .06), "elbowR": Vector3(-.5, .0, -1), "palmR": Vector3(190, 90, 0),
		"footL": Vector3(.46, .16, -.02), "toeL": Vector3(0, 75, 0), "kneeL": 90.0,
		"footR": Vector3(-.34, .16, .04), "toeR": Vector3(0, 100, 0), "kneeR": 85.0, "straight": .4})

## First active frame: the arm stretches a little further.
static func _6lp_impact() -> Dictionary:
	return pose({"handL": Vector3(.8, 1.135, .0), "palmL": Vector3(-6, 0, 0), "straight": .5}, _6lp_strike())

## Frames: startup 9 (hit on 9), active 4, recovery 16 = 29. "step" holds the previous pose
## up to that key and then cuts to it.
static func keys_6lp() -> Array:
	return [
		[0.0, idle(0.0), "linear"],
		[1.0, _6lp_lead1(), "step"],
		[5.0, _6lp_lead2(), "step"],
		[9.0, _6lp_impact(), "step"],
		[21.0, _6lp_strike(), "out"],
		[25.0, blend(_6lp_strike(), idle(0.0), 0.6), "out"],
		[29.0, idle(0.0), "smooth"],
	]

# ---------------------------------------------------------------- 2HK (split kick)
## The 2HK key poses by name, in order: from the crouch she drops into a full straddle split with her back
## to the camera, the right leg sliding out along the floor to the opponent (the hit); then the crossed
## hands re-plant, she pushes off into a handstand-like jump, uncrosses the arms to turn in the air and
## lands in the crouch facing the opponent. Built as trial poses with the user (git history of
## tests/mannequin_preview.gd, mode 2HKvar).
static func poses_2hk() -> Dictionary:
	var cr := crouch()
	var v := {"0_crouch": cr}
	# v2: the legs stay closed until the split, which is only an instant. As they open the upper body
	# folds forward (away from the camera) and the crossed hands, elbows bent, go down to the floor
	# (hidden by the body). Then the hands push off into a handstand-like jump, the arms uncross to
	# add a turn, and she lands facing the opponent again.
	# 2: the split (the hit, an instant): folded forward, the hands on the floor (v5: not crossed).
	var k2 := pose({"hip": Vector3(.3, .2, 0), "pelvis": Vector3(40, -90, 0), "waist": Vector3(65, -90, 0), "chest": Vector3(80, -90, 0), "head": Vector3(45, 0, 0),
		"footR": Vector3(1.08, .1, 0), "toeR": Vector3(-60, 0, 0), "kneeR": -90.0,
		"footL": Vector3(-.48, .1, 0), "toeL": Vector3(-60, 180, 0), "kneeL": -90.0, "straight": 1.0,
		"handR": Vector3(.5, .06, -.42), "elbowR": Vector3(.6, .3, -1), "palmR": Vector3(90, 0, 0),
		"handL": Vector3(.1, .06, -.42), "elbowL": Vector3(-.6, .3, -1), "palmL": Vector3(90, 0, 0)}, cr)
	# 1 (v8): built back from 2: both knees bent (the feet nearer), the forward fold undone, the hips
	# shifted left and the whole body tilted a little left (the head left), so the weight sits a little
	# left of the middle; from here she falls right into the split. v9: the right foot lifted along the
	# tilt, the left knee turned in more (the hips closed).
	var k1 := pose({"hip": Vector3(.16, .42, 0), "pelvis": Vector3(15, -90, -10), "waist": Vector3(20, -90, -15), "chest": Vector3(20, -90, -18), "head": Vector3(15, -40, -10),
		"footR": Vector3(.66, .44, 0), "toeR": Vector3(-20, -60, 0), "kneeR": -90.0,
		"footL": Vector3(-.14, .14, 0), "toeL": Vector3(0, -75, 0), "kneeL": -55.0, "straight": 0.0,
		"handR": Vector3(.4, .36, -.2), "elbowR": Vector3(1, 0, 0), "palmR": Vector3(90, 0, 0),
		"handL": Vector3(.0, .36, -.2), "elbowL": Vector3(-1, 0, 0), "palmL": Vector3(90, 0, 0)}, k2)
	v["1_chamber"] = k1
	# 2b (v5): the hands re-plant, crossed, close to the body under the shoulders, the back rounds, the hips lift a
	# little and the legs start to close, so the weight goes onto the arms before the handstand.
	var k2b := pose({"hip": Vector3(.3, .32, -.02), "pelvis": Vector3(55, -90, 0), "waist": Vector3(85, -90, 0), "chest": Vector3(100, -90, 0), "head": Vector3(60, -20, 0),
		"footR": Vector3(.8, .12, 0), "kneeR": -90.0, "footL": Vector3(-.2, .12, 0), "kneeL": -90.0, "straight": .8,
		"handR": Vector3(.24, .06, -.22), "elbowR": Vector3(1, .2, -.3), "palmR": Vector3(90, 0, 0),
		"handL": Vector3(.38, .06, -.22), "elbowL": Vector3(-1, .2, -.3), "palmL": Vector3(90, 0, 0)}, k2)
	v["2b_plant"] = k2b
	# 3: the hands push off; hips up over the hands, the legs closing as they swing up (handstand-like).
	var k3 := pose({"hip": Vector3(.32, .96, -.25), "pelvis": Vector3(150, -110, 20), "waist": Vector3(158, -110, 15), "chest": Vector3(162, -110, 10), "head": Vector3(150, -120, 0),
		"footR": Vector3(.8, 1.45, -.2), "toeR": Vector3(0, -70, 0), "kneeR": -70.0,
		"footL": Vector3(.4, 1.62, -.2), "toeL": Vector3(0, -70, 0), "kneeL": -70.0, "straight": .5,
		"handR": Vector3(.26, .06, -.3), "elbowR": Vector3(1, 0, 0), "palmR": Vector3(90, 0, 0),
		"handL": Vector3(.38, .06, -.3), "elbowL": Vector3(-1, 0, 0), "palmL": Vector3(90, 0, 0)}, k2b)
	v["3_handstand"] = k3
	# 3b: coming down out of the handstand, still turning; the arms uncrossing, legs tucking. v2: she turns the
	# other way (the long way round, about 270 degrees: past facing away from the opponent, then the camera).
	var k3b := pose({"hip": Vector3(.32, .95, -.1), "pelvis": Vector3(60, -200, 0), "waist": Vector3(50, -205, 0), "chest": Vector3(40, -210, 0), "head": Vector3(20, -240, 0),
		"footR": Vector3(.16, .72, .06), "toeR": Vector3(0, -200, 0), "kneeR": -200.0,
		"footL": Vector3(.3, .78, .1), "toeL": Vector3(0, -200, 0), "kneeL": -200.0, "straight": 0.0}, k3)
	k3b = arm(arm(k3b, "L", -70, 70, 20, 60), "R", 50, 70, -10, 60)
	v["3b_side_turn"] = k3b
	# 4: in the air, upright again and turning back toward the opponent, the arms flung open, knees tucked.
	var k4 := pose({"hip": Vector3(.25, .82, 0), "pelvis": Vector3(10, -350, 0), "waist": Vector3(10, -360, 0), "chest": Vector3(5, -370, 0), "head": Vector3(10, -370, 0),
		"footR": Vector3(.3, .4, .08), "toeR": Vector3(30, 0, 0), "kneeR": 0.0,
		"footL": Vector3(.15, .42, -.08), "toeL": Vector3(30, 0, 0), "kneeL": 0.0, "straight": 0.0}, k3b)
	k4 = arm(arm(k4, "R", 0, 110, -20, 100), "L", 0, 110, -20, 100)
	v["4_air_turn"] = k4
	# The poses above were built with the split's left foot far behind the start. The left leg is the
	# pivot, so the split is moved forward until the left toe is about where it stood in the crouch
	# (SPLIT_2HK); during the hold the whole split slides a little further (SLIDE_2HK); what follows is
	# moved with it.
	v["2_split_hit"] = _shift(k2, SPLIT_2HK)
	for key in ["2b_plant", "3_handstand", "3b_side_turn", "4_air_turn"]:
		v[key] = _shift(v[key], SPLIT_2HK + SLIDE_2HK)
	# 5: landed in the crouch, facing the opponent, TRAVEL_2HK forward of where she started.
	v["5_land"] = _shift(cr, TRAVEL_2HK)
	return v

static func _shift(p: Dictionary, dx: float) -> Dictionary:
	var q := p.duplicate()
	for key in ["hip", "footL", "footR", "handL", "handR"]:
		q[key] = p[key] + Vector3(dx, 0, 0)
	return q

## Frames: startup 10 (hit on 10), active 14, recovery 30 = 54. Each key is one held drawing ("step");
## the split slides forward while held (the 2D sprite moves with the root).
## The move travels forward (the move's "travel" in awari.json, kept equal to these): the poses are
## authored from the starting root. At the hit the root jumps under the hips (.3 ahead of the
## authored split's own origin, plus SPLIT_2HK), slides SLIDE_2HK during the hold, and goes
## AIR_2HK further in the air to the landing.
const SPLIT_2HK := .6
const SLIDE_2HK := .1
const AIR_2HK := .15
const TRAVEL_2HK := .3 + SPLIT_2HK + SLIDE_2HK + AIR_2HK
static func keys_2hk() -> Array:
	var p := poses_2hk()
	return [
		[0.0, p["0_crouch"], "linear"],
		[1.0, p["1_chamber"], "step"],
		[10.0, p["2_split_hit"], "step"],
		[23.0, _shift(p["2_split_hit"], SLIDE_2HK), "linear"],
		[24.0, p["2b_plant"], "step"],
		[31.0, p["3_handstand"], "step"],
		[38.0, p["3b_side_turn"], "step"],
		[44.0, p["4_air_turn"], "step"],
		[51.0, p["5_land"], "step"],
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
	if command != Sk.Cmd.HEAVY and command != Sk.Cmd.FORWARD_HEAVY and command != Sk.Cmd.FORWARD_LIGHT and command != Sk.Cmd.CROUCH_STRONG_KICK:
		return {}
	if not _cache.has(command):
		match command:
			Sk.Cmd.FORWARD_LIGHT: _cache[command] = keys_6lp()
			Sk.Cmd.CROUCH_STRONG_KICK: _cache[command] = keys_2hk()
			_: _cache[command] = keys_5hp()
	return sample(_cache[command], frame)

## Sets an arm by joint angles in the pose's own chest frame, in degrees: the upper arm's extension
## (+ back) and abduction (+ out), the forearm's pitch from hanging (+ forward) and its outward
## angle. The hand follows the forearm, relaxed, palm toward the body. Keeps the joints human
## where hand targets in character space easily twist the shoulder.
static func arm(p: Dictionary, side: String, ext: float, abd: float, fp: float, fo: float) -> Dictionary:
	var e := deg_to_rad(ext); var a := deg_to_rad(abd); var f := deg_to_rad(fp); var o := deg_to_rad(fo)
	var ua := Vector3(-sin(e), -cos(e) * cos(a), cos(e) * sin(a)).normalized()
	var fa := Vector3(sin(f), -cos(f) * cos(o), cos(f) * sin(o)).normalized()
	var el := ua * Mannequin.UPPER_ARM
	var h := el + fa * Mannequin.FOREARM
	var d := h.normalized()
	var z := 1.0 if side == "R" else -1.0
	var q := arm_at(p, side, h, (el - d * el.dot(d)).normalized())
	var chest := Mannequin.turn(p.chest.x, p.chest.y, p.chest.z)
	var b := Mannequin.along(chest * Vector3(fa.x + .15, fa.y, fa.z * z), chest * Vector3(0, 0, -z))
	var eu := b.get_euler(EULER_ORDER_YZX)
	q["palm" + side] = Vector3(-rad_to_deg(eu.z), -rad_to_deg(eu.y), rad_to_deg(eu.x))
	return q

## Turns a hand so the fingers point along `fingers` and the palm faces `facing` (character space).
static func palm(p: Dictionary, side: String, fingers: Vector3, facing: Vector3) -> Dictionary:
	var eu := Mannequin.along(fingers, facing).get_euler(EULER_ORDER_YZX)
	var q := p.duplicate()
	q["palm" + side] = Vector3(-rad_to_deg(eu.z), -rad_to_deg(eu.y), rad_to_deg(eu.x))
	return q

## Sets a hand target and elbow pole given in the chest frame, relative to the shoulder
## (x forward, y up, z outward on either side).
static func arm_at(p: Dictionary, side: String, h: Vector3, pole: Vector3) -> Dictionary:
	var z := 1.0 if side == "R" else -1.0
	var chest := Mannequin.turn(p.chest.x, p.chest.y, p.chest.z)
	var q := p.duplicate()
	q["hand" + side] = shoulder(p, side) + chest * Vector3(h.x, h.y, h.z * z)
	q["elbow" + side] = chest * Vector3(pole.x, pole.y, pole.z * z)
	return q

## The shoulder joint of a pose, as Mannequin.apply_pose places it.
static func shoulder(p: Dictionary, side: String) -> Vector3:
	var z := 1.0 if side == "R" else -1.0
	var waist := Mannequin.turn(p.waist.x, p.waist.y, p.waist.z)
	var chest := Mannequin.turn(p.chest.x, p.chest.y, p.chest.z)
	var ribs: Vector3 = p.hip + waist.y * Mannequin.SPINE * p.spine
	return ribs + chest * Vector3(-0.035 * p.open, Mannequin.CHEST * p.spine - 0.04 + p["shrug" + side], Mannequin.SHOULDER * z)

# ---------------------------------------------------------------- standing, walking, dashing
## The neutral stance, fitted to the Neutral sprite: turned further toward the camera than BASE,
## upright with the chest out, face at three quarters, hands clasped behind the back on the hip pods.
## Moves start and end here; BASE stays the reference the other poses were measured against.
static func stance() -> Dictionary:
	return pose({
		# Hips pushed back (pelvis tipped forward), the back arched so the chest opens, the thighs drawn
		# in at the hip joints, and the face lifted a little along that line.
		"hip": Vector3(-.02, .872, 0), "pelvis": Vector3(8, 42, 0), "waist": Vector3(-2, 44, 0), "chest": Vector3(13, 46, 0), "head": Vector3(-6, 36, 0),
		"footR": Vector3(-.1, .16, .075), "footL": Vector3(.06, .16, -.06), "kneeR": 12.0, "kneeL": 38.0,
		# Hands rest behind on the hip pods, the arms lying along the back. Solved in the chest's own
		# frame so the joints stay human: shoulder extension about 22 deg and abduction about 18 deg,
		# elbows pointing down and back, bent about 54 deg. Converted with a helper in the git-ignored _work/anat/.
		"handR": Vector3(-0.179, 0.941, -0.090), "handL": Vector3(-0.104, 0.941, -0.162),
		"elbowR": Vector3(-0.71, -0.88, -0.16), "elbowL": Vector3(-0.14, -0.88, -0.72),
		"palmR": Vector3(215, 40, 0), "palmL": Vector3(215, 40, 0), "gripR": .8, "gripL": .8, "open": .6, "straight": .4})

static func idle(time: float) -> Dictionary:
	var b := sin(time * TAU / 2.4)
	var s := stance()
	return pose({"hip": s.hip + Vector3(0, -.006 + .006 * b, 0), "chest": s.chest + Vector3(1.5 * b, 0, 0),
		"handR": s.handR + Vector3(0, .008 * b, 0), "handL": s.handL + Vector3(0, .008 * b, 0)}, s)

## One gait, two directions, measured from the sprites. Forward: an upright body with a
## lowered face. Back: hips, chest and face are turned away from the opponent in steps, the
## legs walk off and the eyes stay on the opponent. Knees and elbows are straight.
const WALK := {"cycle": 1.22, "way": 1.0, "legs": 16.0, "lane": .02, "hip": Vector3(-.01, .872, 0), "feet": .0,
	"pelvis": Vector3(0, 44, 0), "waist": Vector3(2, 42, 0), "chest": Vector3(6, 40, 0), "head": Vector3(18, 42, 0), "open": .3,
	"twist": 10.0, "sway": 8.0, "start": .46}
const WALK_BACK := {"cycle": 1.32, "way": -1.0, "legs": 154.0, "lane": -.02, "hip": Vector3(-.075, .876, 0), "feet": -.045,
	"pelvis": Vector3(-4, 124, 0), "waist": Vector3(-6, 114, 0), "chest": Vector3(-8, 105, 0), "head": Vector3(3, 60, 0), "open": .8,
	"twist": 9.0, "sway": 7.0, "start": .46}
const STANCE := 0.5           # part of the cycle a foot is on the ground
const HEEL := Vector2(-.068, -.16)
const BALL := Vector2(.1, -.16)
const TOE := Vector2(.168, -.15)

## Ankle (along the walking direction, height) and foot pitch. While the foot is down it moves
## exactly as fast as the ground: it lands on the heel, lies flat, then rolls off the ball.
static func _step(ph: float, cycle: float) -> Vector3:
	if ph < STANCE:
		var t := ph / STANCE
		var at := (STANCE * .5 - ph) * cycle
		var pitch := -16.0 * (1.0 - smoothstep(0.0, .22, t)) + 14.0 * pow(maxf(0.0, (t - .55) / .45), 1.6)
		var pivot := HEEL if pitch < 0.0 else BALL
		var ankle := Vector2(at + pivot.x, 0) - pivot.rotated(-deg_to_rad(pitch))
		return Vector3(ankle.x, maxf(ankle.y, _clear(pitch)), pitch)
	# Swing: the shin trails until the knees have passed each other, then the leg reaches out.
	var off := _step(STANCE - .0001, cycle)
	var land := _step(0.0, cycle)
	var s := (ph - STANCE) / (1.0 - STANCE)
	var speed := cycle * (1.0 - STANCE)
	var x := _hermite(off.x, land.x, -speed * .9, -speed * .25, pow(s, 1.5))
	var pitch2 := lerpf(off.z + 42.0 * sin(PI * minf(s * 1.1, 1.0)), land.z, smoothstep(.4, .95, s))
	var y := lerpf(off.y, land.y, smoothstep(0.0, 1.0, s)) + .1 * sin(PI * pow(s, .8))
	return Vector3(x, maxf(y, _clear(pitch2) + .012 * sin(PI * s)), pitch2)

## Lowest ankle height that keeps the sole above the floor.
static func _clear(pitch: float) -> float:
	return -TOE.rotated(-deg_to_rad(pitch)).y

static func _hermite(a: float, b: float, ma: float, mb: float, t: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * a + (t3 - 2 * t2 + t) * ma + (3 * t2 - 2 * t3) * b + (t3 - t2) * mb

## walked = meters since the walk began. The right foot leaves the ground first.
static func walk(walked: float, g: Dictionary) -> Dictionary:
	var phase: float = g.start + walked / g.cycle
	var way: float = g.way
	var swing := cos(phase * TAU)              # +1 = right foot in front
	var weight := sin((phase - .02) * TAU)     # +1 = standing on the right foot
	var bounce := -cos((phase - .02) * TAU * 2.0)
	# The hip over the standing leg rises and pushes out; the shoulders tilt the other way.
	var p := pose({
		"hip": g.hip + Vector3(0, .009 * bounce, 0) + turned(Vector3(0, 0, .022 * weight), g.pelvis.y),
		"pelvis": g.pelvis + Vector3(0, -g.twist * swing, -g.sway * weight),
		"waist": g.waist + Vector3(0, -g.twist * .2 * swing, g.sway * .4 * weight),
		"chest": g.chest + Vector3(1.0 * bounce, g.twist * .7 * swing, g.sway * .5 * weight),
		"head": g.head + Vector3(-1.0 * bounce, 0, 0), "open": g.open, "straight": 1.0})
	var front := turned(Vector3(1, 0, 0), p.chest.y)
	var right := turned(Vector3(0, 0, 1), p.chest.y)
	var neck: Vector3 = p.hip + Mannequin.turn(p.waist.x, p.waist.y).y * .18 + Mannequin.turn(p.chest.x, p.chest.y).y * .19
	for side in ["R", "L"]:
		var sign_ := 1.0 if side == "R" else -1.0
		var step := _step(fposmod(phase + (0.0 if side == "R" else .5), 1.0), g.cycle)
		var socket := turned(Vector3(0, 0, sign_ * .085), g.pelvis.y).x   # the hips are turned: keep both steps equal
		p["foot" + side] = Vector3(g.feet + step.x * way + socket * .35, step.y, sign_ * g.lane)
		p["toe" + side] = Vector3(step.z, g.legs, 0)
		p["knee" + side] = g.legs
		# The arm swings against its own leg, a little late; the hand trails behind the forearm.
		var a := -sign_ * cos((phase - .05) * TAU)
		var late := -sign_ * cos((phase - .12) * TAU)
		var shoulder := neck + right * Mannequin.SHOULDER * sign_
		var reach: Vector3   # shoulder -> wrist
		if way > 0.0:
			var r := deg_to_rad(8.0 + 34.0 * a)
			reach = Vector3(sin(r) * .385, -cos(r) * .385, sign_ * .14)
			p["palm" + side] = Vector3(174.0 - 36.0 * late, 20.0 * sign_, 8.0 * sign_)
		else:
			# The sprite shows one end of this swing: right arm ahead, left arm behind. Both
			# hands pass on the camera side of the hips.
			var x := -.13 - .07 * a if side == "R" else .09 - .11 * a
			var z := .15 if side == "R" else .2 + .07 * a
			reach = Vector3(x, -sqrt(.41 * .41 - x * x - z * z), z)
			var x_late := -.13 - .07 * late if side == "R" else .09 - .11 * late
			p["palm" + side] = Vector3(180.0 - rad_to_deg(atan2(x_late, .4)), 35.0 * sign_, 0)
		p["hand" + side] = shoulder + reach
		p["elbow" + side] = Vector3(-way, -.1, .45 * sign_)
	return p

static func turned(v: Vector3, yaw: float) -> Vector3:
	return Mannequin.turn(0, yaw) * v

## A long, low glide on the left foot with the right leg trailing (one held pose in 2D).
static func dash(time: float) -> Dictionary:
	var w := sin(time * TAU * 3.0)
	return pose({
		"hip": Vector3(-.15, .47 + .008 * w, 0), "pelvis": Vector3(56, 18, 0), "waist": Vector3(70, 18, 0), "chest": Vector3(80 + 1.5 * w, 16, 0), "head": Vector3(56, 14, 0),
		"handR": Vector3(-.2, .7 + .015 * w, .26), "handL": Vector3(.58, .42 - .01 * w, -.18), "elbowR": Vector3(0, 1, .4), "elbowL": Vector3(0, -1, -.3),
		"palmR": Vector3(-80, 0, 0), "palmL": Vector3(100, 0, 0),
		"footR": Vector3(-.74, .39 + .012 * w, .06), "toeR": Vector3(100, 4, 0), "kneeR": 0.0,
		"footL": Vector3(.22, .16, -.07), "toeL": Vector3(0, 10, 0)})

# ---------------------------------------------------------------- backstep (one full turn)
static func keys_backstep(k2: float, k3: float) -> Array:
	var hug := {"handR": Vector3(.16, 1.16, -.03), "handL": Vector3(.14, 1.08, .05), "elbowR": Vector3(.2, -1, .8), "elbowL": Vector3(.2, -1, -.8),
		"palmR": Vector3(30, -60, 0), "palmL": Vector3(60, 60, 0),
		"pelvis": Vector3(6, 0, 0), "waist": Vector3(10, 0, 0), "chest": Vector3(16, 0, 0), "head": Vector3(8, 0, 0)}
	var push := pose(hug)
	push = pose({"hip": Vector3(-.04, .83, 0), "footR": Vector3(.1, .47, .22), "toeR": Vector3(30, 40, 0), "kneeR": 75.0, "gripR": 1.0, "gripL": 1.0, "footL": Vector3(.2, .22, -.42), "toeL": Vector3(38, 20, 0), "kneeL": -20.0, "spin": 50.0}, push)
	var around := pose({"hip": Vector3(0, .96, 0), "footR": Vector3(.18, .58, .1), "toeR": Vector3(45, 0, 0), "kneeR": 0.0, "footL": Vector3(-.42, .36, -.06), "toeL": Vector3(70, 0, 0), "kneeL": 0.0, "spin": 165.0, "head": Vector3(8, 20, 0)}, push)
	var back := pose({"hip": Vector3(.0, 1.0, 0), "footR": Vector3(-.08, .68, .42), "toeR": Vector3(60, 0, 0), "kneeR": 40.0, "footL": Vector3(0, .35, -.4), "toeL": Vector3(70, 0, 0), "spin": 268.0,
		"handR": Vector3(.08, 1.12, .22), "handL": Vector3(.06, 1.12, -.22), "elbowR": Vector3(-1, -.3, .8), "elbowL": Vector3(-1, -.3, -.8), "head": Vector3(0, 60, 0)}, around)
	var land := pose({"hip": Vector3(-.06, .86, 0), "pelvis": Vector3(-6, 30, 0), "waist": Vector3(4, 30, 0), "chest": Vector3(12, 30, 0), "head": Vector3(10, 25, 0),
		"handR": Vector3(-.42, 1.12, .2), "handL": Vector3(.42, 1.08, -.12), "elbowR": Vector3(-.3, -1, .3), "elbowL": Vector3(.2, -1, -.2),
		"palmR": Vector3(10, 180, 0), "palmL": Vector3(10, 0, 0),
		"footR": Vector3(-.02, .21, .09), "toeR": Vector3(34, 22, 0), "footL": Vector3(.46, .46, -.08), "toeL": Vector3(14, 10, 0), "spin": 360.0})
	var settle := pose({"hip": Vector3(-.06, .81, 0), "footR": Vector3(-.06, .16, .09), "toeR": Vector3(0, 22, 0), "footL": Vector3(.2, .18, -.08), "toeL": Vector3(0, 16, 0),
		"handR": Vector3(-.36, 1.0, .2), "handL": Vector3(.34, .98, -.12)}, land)
	return [[0.0, push, "linear"], [k2 * .5, around, "linear"], [k2 - 1.0, pose({"spin": 195.0}, around), "linear"], [k2 + 1.0, back, "linear"], [k3 - 2.0, pose({"spin": 285.0}, back), "linear"], [k3, land, "linear"], [k3 + 5.0, settle, "smooth"], [k3 + 10.0, blend(settle, pose({"spin": 360.0}), .6), "smooth"]]

static func backstep(f: Fighter) -> Dictionary:
	var loco := f.locomotion()
	if not _cache.has("backstep"):
		_cache["backstep"] = keys_backstep(float(loco.pose1EndFrame), float(loco.pose2EndFrame))
	return sample(_cache["backstep"], (f.def.backstepSeconds - f.remaining_lock_frames() / 60.0) * 60.0)

# ---------------------------------------------------------------- crouching
static func crouch() -> Dictionary:
	return pose({"hip": Vector3(-.23, .42, 0), "pelvis": Vector3(20, 16, 0), "waist": Vector3(42, 16, 0), "chest": Vector3(36, 16, 0), "head": Vector3(4, 14, 0),
		"handR": Vector3(.2, .54, .17), "handL": Vector3(.26, .5, -.12), "elbowR": Vector3(-.4, -1, .5), "elbowL": Vector3(-.4, -1, -.5),
		"palmR": Vector3(130, -10, 0), "palmL": Vector3(130, 10, 0),
		"footR": Vector3(-.09, .16, .09), "footL": Vector3(.05, .16, -.08), "toeR": Vector3(0, 12, 0), "toeL": Vector3(0, 12, 0)})

static func crouch_guard() -> Dictionary:
	return pose({"waist": Vector3(48, 18, 0), "chest": Vector3(46, 20, 0), "head": Vector3(16, 14, 0), "handR": Vector3(.22, .68, .14), "handL": Vector3(.33, .82, -.1), "gripL": 1.0,
		"elbowR": Vector3(0, -1, .5), "elbowL": Vector3(.4, -1, -.4), "palmR": Vector3(-10, 60, 0), "palmL": Vector3(-20, -60, 0)}, crouch())

static func crouch_hit() -> Dictionary:
	return pose({"hip": Vector3(-.24, .4, 0), "waist": Vector3(46, 20, 0), "chest": Vector3(52, 22, 0), "head": Vector3(56, 16, 0)}, crouch())

# ---------------------------------------------------------------- air
static func jump(vertical_speed: float) -> Dictionary:
	var rise := pose({
		"hip": Vector3(-.01, .735, 0), "gripR": 1.0, "gripL": 1.0, "pelvis": Vector3(4, 34, 0), "waist": Vector3(2, 32, 0), "chest": Vector3(4, 32, 0), "head": Vector3(0, 24, 0),
		"handR": Vector3(-.17, 1.06, .2), "handL": Vector3(.25, 1.0, -.08), "elbowR": Vector3(-.4, -1, .5), "elbowL": Vector3(.1, -1, -.4), "palmR": Vector3(10, 30, 0), "palmL": Vector3(10, 30, 0),
		"footR": Vector3(-.33, .2, .1), "toeR": Vector3(62, 14, 0), "footL": Vector3(.0, .37, -.08), "toeL": Vector3(66, 14, 0)})
	var fall := pose({
		"hip": Vector3(-.09, .63, 0), "pelvis": Vector3(24, 34, 0), "waist": Vector3(10, 32, 0), "chest": Vector3(6, 30, 0), "head": Vector3(14, 24, 0),
		"handR": Vector3(-.33, .8, .24), "handL": Vector3(.26, .78, -.14), "elbowR": Vector3(-1, .2, .5), "elbowL": Vector3(.2, .2, -.8), "palmR": Vector3(100, 170, 0), "palmL": Vector3(92, 10, 0),
		"footR": Vector3(-.16, .3, .1), "toeR": Vector3(58, 16, 0), "footL": Vector3(-.02, .21, -.08), "toeL": Vector3(60, 16, 0)})
	return blend(rise, fall, smoothstep(1.5, -3.0, vertical_speed) if vertical_speed < 1.5 else 0.0)

## Faces the camera, legs streaming behind (the sprite's 0.85 m offset is already included).
static func air_dash(time: float) -> Dictionary:
	var w := sin(time * TAU * 3.0) * .012
	return pose({
		"hip": Vector3(.0, 1.2, 0), "gripR": 1.0, "gripL": 1.0, "pelvis": Vector3(20, 62, 0), "waist": Vector3(6, 66, 0), "chest": Vector3(6, 66, 0), "head": Vector3(4, 34, 0),
		"handR": Vector3(-.2, 1.55, .18), "handL": Vector3(.17, 1.55, .08), "elbowR": Vector3(-.5, -1, 0), "elbowL": Vector3(.6, -1, 0), "palmR": Vector3(10, 60, 0), "palmL": Vector3(10, 60, 0),
		"footR": Vector3(-.72, .92 + w, -.02), "toeR": Vector3(14, 180, 0), "kneeR": 70.0,
		"footL": Vector3(-.36, .72 - w, .1), "toeL": Vector3(54, 170, 0), "kneeL": 60.0})

# ---------------------------------------------------------------- hit and guard
static func hit() -> Dictionary:
	return pose({"hip": Vector3(.02, .84, 0), "pelvis": Vector3(-12, 32, 0), "waist": Vector3(-34, 30, 0), "chest": Vector3(-34, 28, 0), "head": Vector3(6, 20, 0),
		"handR": Vector3(-.43, .97, .24), "handL": Vector3(.2, 1.12, -.2), "elbowR": Vector3(-.3, -.4, .6), "elbowL": Vector3(.2, -1, -.3), "palmR": Vector3(120, 170, 0), "palmL": Vector3(60, 10, 0),
		"footR": Vector3(-.19, .16, .1), "footL": Vector3(.22, .16, -.08)})

## Turned to the camera: one forearm over the head, the other across the chest.
static func guard_stand() -> Dictionary:
	return pose({"hip": Vector3(.0, .86, 0), "pelvis": Vector3(2, 78, 0), "waist": Vector3(2, 78, 0), "chest": Vector3(4, 78, 0), "head": Vector3(12, 70, 0),
		"handL": Vector3(-.16, 1.6, .16), "elbowL": Vector3(1, .8, .2), "palmL": Vector3(90, 180, 0),
		"handR": Vector3(.06, 1.13, .2), "elbowR": Vector3(-1, -.8, .3), "palmR": Vector3(14, 40, 0),
		"footR": Vector3(-.17, .16, .0), "footL": Vector3(.15, .16, .0), "toeR": Vector3(0, 60, 0), "toeL": Vector3(0, 60, 0), "kneeR": 60.0, "kneeL": 110.0})

## Returns {} when there is no 3D motion yet (the 2D sprite is shown instead).
## walked = meters moved since `shown` began.
static func for_fighter(f: Fighter, shown: String, time: float, walked: float) -> Dictionary:
	if f.phase == Sk.Phase.ATTACK and f.current_move != null:
		# Key poses are authored from the move's starting root; take off what the root has travelled.
		var a := attack(f.current_move.command, f.timer * 60.0)
		var back := f.current_move.travel_at(f.timer * 60.0)
		var up := f.move_lift()
		if (back != 0.0 or up != 0.0) and not a.is_empty():
			a = a.duplicate()
			for key in ["hip", "footL", "footR", "handL", "handR"]:
				a[key] = a[key] + Vector3(-back, up, 0)
		return a
	if shown.begins_with("Backstep"):
		return backstep(f)
	match shown:
		"Idle": return idle(time)
		"Crouch": return crouch()
		"JumpAscent", "JumpDescent": return jump(INF if f.phase == Sk.Phase.TAKEOFF else f.vertical_speed)
		"AirDash": return air_dash(time)
		"StandingGuard": return guard_stand()
		"Provisional 5Hit": return hit()
		"Provisional 2Guard": return crouch_guard()
		"Provisional 2Hit": return crouch_hit()
		"Walk": return walk(walked, WALK)
		"BackwardWalk": return walk(walked, WALK_BACK)
		"Dash": return dash(time)
	return {}

## Frames used to blend from the previous action into this one.
static func blend_frames(f: Fighter, shown: String) -> float:
	if f.phase == Sk.Phase.ATTACK or shown.contains("Hit"):
		return 2.0
	if shown.begins_with("Backstep") or shown == "AirDash" or shown.contains("Guard"):
		return 3.0
	if shown.contains("Walk"):
		return 7.0
	return 5.0
