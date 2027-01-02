class_name AquariumStage
extends BTStage3D
## The tank in 3D: animals that swim to the food you drop, helpers on the sand, spots on the glass,
## and round it the room with its visitors, or the open sea.

signal eaten(id: String, where: Vector3)
signal patient_fed(where: Vector3)
signal wiped(where: Vector3)
signal dropped(ok: bool)

const MOST := 9
## Length of each animal as a share of the tank, and its speed.
const SHAPE := {"goldfish": [0.15, 90], "guppy": [0.1, 120], "angelfish": [0.16, 70], "clownfish": [0.11, 110], "seahorse": [0.14, 40], "tang": [0.15, 110],
	"pufferfish": [0.16, 60], "jellyfish": [0.18, 35], "octopus": [0.2, 55], "turtle": [0.22, 65], "manta": [0.3, 80], "whaleshark": [0.44, 60]}
const SPOTS := [Vector2(0.12, 0.34), Vector2(0.86, 0.4), Vector2(0.31, 0.62), Vector2(0.68, 0.28), Vector2(0.5, 0.48), Vector2(0.9, 0.66), Vector2(0.1, 0.6), Vector2(0.38, 0.32), Vector2(0.74, 0.58), Vector2(0.58, 0.68)]
const BOX := [Vector3(7.4, 4.9, 4.4), Vector3(8.4, 5.2, 4.8), Vector3(9.4, 5.8, 5.6), Vector3(10.6, 6.4, 6.6), Vector3(11.6, 6.8, 7.4)]
const TALL := {"snail": 1.0, "shrimp": 1.1, "starfish": 1.1, "arch": 2.3, "plant": 2.3, "seagrass": 2.4, "coral_red": 1.5, "coral_fan": 1.9}
const GUESTS := ["bear", "rabbit", "mouse", "panda", "keeper"]
const SAND := 0.34
var game: AquariumGame
var _fish: Array = []
var _food: Array = []
var _gone := {}
var _tank := -1
var _leaving := {}
var _breath: Array = []
var _built := -1
var _water := MeshInstance3D.new()
var _top := MeshInstance3D.new()

func _ready() -> void:
	super()
	turn_hint_at = 0.27
	models("res://assets/models.bin")
	idle_turn = 0.0
	idle_swing = 0.45
	yaw = 0.3
	pitch = 0.2
	pitch_min = 0.02
	pitch_max = 1.0
	for m in [_water, _top]:
		var s := StandardMaterial3D.new()
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.cull_mode = BaseMaterial3D.CULL_DISABLED if m == _top else BaseMaterial3D.CULL_BACK
		m.mesh = BoxMesh.new() if m == _water else PlaneMesh.new()
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.add_child(m)
	(_top.material_override as StandardMaterial3D).albedo_color = Color(0.8, 0.97, 1.0, 0.3)
	_build()

func box() -> Vector3:
	return BOX[game.at]

func _add(id: String, patient: bool) -> void:
	var b := box()
	var p := Vector3(randf_range(-0.36, 0.36) * b.x, randf_range(0.3, 0.75) * b.y, randf_range(-0.3, 0.3) * b.z)
	_fish.append({"id": id, "patient": patient, "p": p, "v": Vector3.ZERO, "to": Vector3.ZERO, "wait": 0.0, "yaw": randf() * TAU, "k": randf_range(0.9, 1.08), "s": randf() * TAU, "bite": 0.0, "born": 0.0, "food": {}})

## Match the swimmers to what lives in this tank.
func sync() -> void:
	if _tank != game.at:
		_tank = game.at
		_fish.clear()
		_food.clear()
		_gone.clear()
	var want := {}
	for a in game.tanks[game.at].animals:
		want[a] = mini(int(game.tanks[game.at].animals[a]), MOST)
	for a in want:
		var have := _fish.filter(func(f: Dictionary) -> bool: return f.id == a and not f.patient).size()
		while have < want[a]:
			_add(a, false)
			have += 1
	var ill: String = game.patient().id if game.patient_here() else ""
	_fish = _fish.filter(func(f: Dictionary) -> bool: return f.id == ill if f.patient else want.has(f.id))
	if ill != "" and not _fish.any(func(f: Dictionary) -> bool: return f.patient):
		_add(ill, true)

func farewell(id: String) -> void:
	if BT.motion():
		_leaving = {"id": id, "t": 0.0}

func _wide(f: Dictionary) -> float:
	return box().x * 0.86 * float(SHAPE[f.id][0]) * f.k

## The two nearest animals go for each flake, so the rest keep their place.
func _share_food() -> void:
	for f in _fish:
		f.food = {}
	for c in _food:
		var free := _fish.filter(func(f: Dictionary) -> bool: return f.food.is_empty() and (not f.patient or game.patient_eats()))
		free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _reach(a, c.p) < _reach(b, c.p))
		for f in free.slice(0, 2):
			f.food = c

func _reach(f: Dictionary, p: Vector3) -> float:
	return (f.p as Vector3).distance_to(p) * (0.4 if f.patient else 1.0)

func _swim(f: Dictionary, delta: float) -> void:
	var b := box()
	var w := _wide(f)
	f.born += delta
	f.bite = maxf(f.bite - delta * 2.5, 0.0)
	if BT.motion() and randf() < delta * (3.0 if f.bite > 0.0 else 0.15):
		_breath.append({"p": f.p + Vector3(sin(f.yaw), 0.2, cos(f.yaw)) * w * 0.45, "t": 0.0, "r": randf_range(0.6, 1.3)})
	f.wait -= delta
	var target: Dictionary = f.food
	if not target.is_empty() and target.gone:
		target = {}
	var edge := Vector3(maxf(b.x * 0.5 - w * 0.5, 0.4), 0, maxf(b.z * 0.5 - w * 0.45, 0.3))
	var low := SAND + w * (0.5 if f.id in ["seahorse", "octopus", "jellyfish"] else 0.28) + 0.15
	var high := b.y - 0.5 - w * 0.25
	if f.wait <= 0.0 or f.to == Vector3.ZERO:
		f.wait = randf_range(3.0, 7.0)
		f.to = Vector3(randf_range(-edge.x, edge.x), randf_range(low, maxf(high, low)), randf_range(-edge.z, edge.z))
	var speed: float = float(SHAPE[f.id][1]) * 0.0115 * (1.0 if target.is_empty() else 2.6)
	var goal: Vector3 = f.to if target.is_empty() else target.p
	var way: Vector3 = goal - f.p
	var mouth := w * 0.42 + 0.25
	if not target.is_empty() and way.length() < mouth:
		target.gone = true
		f.bite = 1.0
		if f.patient:
			if game.feed_patient():
				patient_fed.emit(f.p)
		else:
			eaten.emit(f.id, f.p)
	var want := way.normalized() * speed if way.length() > 0.25 else Vector3.ZERO
	if target.is_empty():
		for o in _fish:
			var gap: Vector3 = f.p - o.p
			var room := (w + _wide(o)) * 0.42
			if o != f and gap.length() < room:
				want += (gap / maxf(gap.length(), 0.05)) * (1.0 - gap.length() / room) * 1.2
	f.v = (f.v as Vector3).lerp(want, 1.0 - exp(-delta * 1.8))
	f.p += f.v * delta
	f.p = (f.p as Vector3).clamp(Vector3(-edge.x, minf(low, high), -edge.z), Vector3(edge.x, maxf(high, low), edge.z))
	if Vector2(f.v.x, f.v.z).length() > 0.08:
		f.yaw = lerp_angle(f.yaw, atan2(f.v.x, f.v.z), 1.0 - exp(-delta * 3.5))

# ---- fingers ----
func _tap(at: Vector2) -> void:
	touch(at)

func _hold(at: Vector2) -> void:
	feed(at)

func slime_at(i: int) -> Vector3:
	var b := box()
	return Vector3((SPOTS[i].x - 0.5) * b.x * 0.92, (1.0 - SPOTS[i].y) * b.y, (b.z * 0.5 + 0.05) * (1.0 if i % 3 else -1.0))

func touch(p: Vector2) -> void:
	for i in _spots():
		var at := slime_at(i)
		if not _gone.has(i) and p.distance_to(spot(at)) < maxf(scale_at(at) * 0.55, 34.0):
			_wipe(i)
			return
	feed(p)

func _wipe(i: int) -> void:
	_gone[i] = 9.0
	game.wipe()
	burst(slime_at(i), Color("a8e04a"), 10, 1.8, 3.0)
	wiped.emit(slime_at(i))

## Keyboard play.
func wipe_next() -> void:
	for i in _spots():
		if not _gone.has(i):
			_wipe(i)
			return

## Food goes in where the finger points, in the middle of the tank as seen from here.
func feed(p: Vector2) -> void:
	var r := ray(p)
	var n: Vector3 = cam.basis.z
	var mid := Vector3(0, box().y * 0.5, 0)
	var along: float = (r[1] as Vector3).dot(n)
	_drop(r[0] + r[1] * ((mid - r[0]).dot(n) / along) if absf(along) > 0.01 else mid)

func _drop(at: Vector3) -> void:
	var b := box()
	var fine := game.drop_food()
	if fine:
		_food.append({"p": at.clamp(Vector3(-b.x * 0.44, SAND + 0.6, -b.z * 0.4), Vector3(b.x * 0.44, b.y - 0.35, b.z * 0.4)), "t": 0.0, "s": randf() * TAU, "gone": false})
	dropped.emit(fine)

func spots() -> int:
	var n := 0
	for i in _spots():
		if not _gone.has(i):
			n += 1
	return n

## One flake, close to somebody. The animal being nursed comes first.
func feed_one() -> void:
	if _fish.is_empty():
		return
	var who: Dictionary = _fish.pick_random()
	if game.patient_eats():
		for f in _fish:
			if f.patient:
				who = f
	_drop(who.p + Vector3(randf_range(-1, 1), 1.5, randf_range(-0.6, 0.6)))

func _spots() -> int:
	return clampi(floori((96.0 - float(game.tanks[game.at].water)) / 8.0), 0, SPOTS.size())

# ---- the place ----
func _build() -> void:
	if _built == game.at:
		return
	_built = game.at
	var b := box()
	fit = Vector2(b.x * 1.3, b.y * 1.62)
	target = Vector3(0, b.y * 0.46, 0)
	clear_still()
	var edge := Color("f4fbff")
	var sea := game.at > 2
	match game.cfg.tanks[game.at].scene:
		"bowl":
			air(Color("6fb4d8"), Color("b8dcec"), Color("a87850"), 0.0)
			light(Vector3(-48, 32, 0), Color("fff0d4"), 0.62, Color("d0d8ec"), 0.44)
			for x in 9:
				slab(Vector3((x - 4) * 2.4, -1.7, 0), Vector3(2.34, 0.3, 22), [Color("b88658"), Color("a87a4e"), Color("c09062")][x % 3])
			still_t("stand", Transform3D(Basis.from_scale(Vector3(b.x + 0.5, 1.7, b.z + 0.5)), Vector3.ZERO))
		"reef":
			air(Color("1d3f86"), Color("3f7cc4"), Color("24406e"), 0.0)
			light(Vector3(-52, 32, 0), Color("e8f6ff"), 0.74, Color("a8c4f0"), 0.5)
			for x in 7:
				for z in 7:
					slab(Vector3((x - 3) * 3.0, -1.7, (z - 3) * 3.0), Vector3(2.96, 0.3, 2.96), Color("3a5c9a") if (x + z) % 2 else Color("456cae"))
			still_t("stand", Transform3D(Basis.from_scale(Vector3(b.x + 0.5, 1.7, b.z + 0.5)), Vector3.ZERO), Color("7a9ad8"))
			edge = Color("bfe4ff")
		_:
			air(Color("1c7fc4"), Color("2f9cd0"), Color("1a5f94"), 0.0)
			light(Vector3(-62, 28, 0), Color("dcf6ff"), 0.7, Color("8fc4ec"), 0.56)
			slab(Vector3(0, -0.5, 0), Vector3(160, 1, 160), Color("9a9c80"))
			for i in 60:
				var a := i * 2.4
				var r := 12.5 + sqrt(i) * 2.2
				var what: String = ["kelp", "rock", "coral_pink", "seagrass", "kelp", "coral_red", "anemone", "coral_fan"][i % 8]
				still(what, Vector3(sin(a) * r, -0.5, cos(a) * r), a, {"kelp": 1.5, "rock": 2.6, "seagrass": 2.4}.get(what, 2.2), Color("a8c8e8"))
			edge = Color("ffe08a")
	# The glass box: its edges, the sand and what lies on it.
	var t := 0.13
	for y in [0.0, b.y]:
		for k in [-1.0, 1.0]:
			_bar(Vector3(0, y, k * b.z * 0.5), Vector3(b.x + t, t, t), edge)
			_bar(Vector3(k * b.x * 0.5, y, 0), Vector3(t, t, b.z + t), edge)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_bar(Vector3(x * b.x * 0.5, b.y * 0.5, z * b.z * 0.5), Vector3(t, b.y, t), edge)
	slab(Vector3(0, SAND, 0), Vector3(b.x - 0.1, SAND - 0.02, b.z - 0.1), Color("d8b878") if not sea else Color("c8b888"))
	for i in 46:
		var a := i * 2.4
		var r := sqrt((i + 0.5) / 46.0)
		still("pebble", Vector3(sin(a) * r * b.x * 0.47, SAND - 0.02, cos(a) * r * b.z * 0.45), a, 0.8 + 0.25 * (i % 4), [Color("ff9ab0"), Color("fff6e0"), Color("8fd6e8"), Color("ffd27a"), Color("c8b0e0")][i % 5])
	still("shell", Vector3(b.x * 0.3, SAND, b.z * 0.36), 0.5, 1.6)
	still(["castle", "chest", "chest", "chest", "castle"][game.at], Vector3(-b.x * 0.3, SAND - 0.03, -b.z * 0.26), 0.35, 1.5)
	keep()
	(_water.mesh as BoxMesh).size = Vector3(b.x - 0.05, b.y - 0.35, b.z - 0.05)
	_water.position = Vector3(0, (b.y - 0.35) * 0.5, 0)
	(_top.mesh as PlaneMesh).size = Vector2(b.x - 0.05, b.z - 0.05)
	_top.position = Vector3(0, b.y - 0.33, 0)

func _bar(at: Vector3, s: Vector3, c: Color) -> void:
	still_t("post", Transform3D(Basis.from_scale(s), at - Vector3(0, s.y * 0.5, 0)), c)

func _scene(real: float) -> void:
	var delta := real * Engine.time_scale
	var calm := 1.0 if BT.motion() else 0.0
	sync()
	_build()
	var b := box()
	for f in _food:
		f.t += delta
		f.p.y = maxf(f.p.y - delta * 0.62, SAND + 0.1)
		f.p.x += sin(_clock * 3.0 + f.s) * delta * 0.15
		if f.t > 11.0 and not f.gone:
			f.gone = true
			game.leftover()
	_food = _food.filter(func(f: Dictionary) -> bool: return not f.gone)
	_share_food()
	for f in _fish:
		_swim(f, minf(delta, 0.25))
	for k in _gone.keys():
		_gone[k] -= delta
		if _gone[k] <= 0.0:
			_gone.erase(k)
	for f in _fish:
		_animal(f, calm)
	for c in _food:
		put("flake", c.p, _clock * calm + c.s, 1.5)
	for q in _breath:
		q.t += real
		q.p += Vector3(sin(_clock * 5.0 + q.r * 9.0) * 0.2, 1.3, 0) * real
		if q.p.y < b.y - 0.4:
			put("bubble", q.p, 0.0, q.r)
	_breath = _breath.filter(func(q: Dictionary) -> bool: return q.t < 4.0)
	# Two lines of air from the pump.
	if calm > 0.0:
		for i in 22:
			var u := fmod(_clock * 0.28 + i / 11.0, 1.0)
			var side := -1.0 if i < 11 else 1.0
			put("bubble", Vector3(side * b.x * 0.43 + 0.1 * sin(u * 14.0 + i), SAND + u * (b.y - 0.8), -b.z * 0.38), 0.0, 0.5 + 0.5 * u)
	var dirt := 1.0 - float(game.tanks[game.at].water) / 100.0
	(_water.material_override as StandardMaterial3D).albedo_color = Color(0.12, 0.55, 0.9, 0.24).lerp(Color(0.42, 0.52, 0.08, 0.62), clampf(dirt, 0.0, 1.0))
	for i in _spots():
		if not _gone.has(i):
			put("slime", slime_at(i), 0.0, 1.5 + 0.06 * sin(_clock * 2.0 + i) * calm)
	_floor(calm)
	_around(calm)
	if not _leaving.is_empty():
		_leaving.t += delta
		var q: float = _leaving.t / 3.0
		var at := Vector3(0, b.y * 0.5, 0).lerp(Vector3(-b.x * 0.9, b.y * 1.7, -b.z * 1.2), q)
		put(_leaving.id, at + Vector3(0, sin(q * PI) * 1.4, 0), -2.2, 2.4 * (1.0 - q * 0.6), Color(_clock * 6.0, 1, 0.2, 0))
		for i in 5:
			put("heart", at + Vector3(sin(i * 1.9 + _clock * 2.0), 0.5 + i * 0.3, cos(i * 1.9)), yaw, 0.8)
		if _leaving.t > 3.0:
			_leaving = {}

## Helpers stand on the sand, all over the tank.
func _floor(calm: float) -> void:
	var b := box()
	var n := 0
	for h in game.cfg.helpers:
		for i in mini(int(game.tanks[game.at].helpers.get(h.id, 0)), 4):
			var a := n * 2.4 + 0.6
			var r := 0.5 + 0.4 * fmod(n * 0.618, 1.0)
			var at := Vector3(sin(a) * r * b.x * 0.47, SAND - 0.02, cos(a) * r * b.z * 0.42)
			var face := a
			var go := 0.0
			if h.id in ["snail", "shrimp"]:
				var w := _clock * (0.16 if h.id == "snail" else 0.4) * calm + n * 2.0
				at += Vector3(sin(w), 0, cos(w)) * 0.7
				at = at.clamp(Vector3(-b.x * 0.45, 0, -b.z * 0.43), Vector3(b.x * 0.45, 9, b.z * 0.43))
				face = w + PI * 0.5
				go = calm
			put(h.id, at, face, float(TALL.get(h.id, 1.6)) * (0.9 + 0.1 * (n % 3)), Color(_clock * 9.0 + n, go, 0, 0))
			n += 1

func _animal(f: Dictionary, calm: float) -> void:
	var w: float = _wide(f) * (1.0 + 0.16 * f.bite) * minf(f.born * 3.0 + 0.2, 1.0)
	var upright: bool = f.id in ["seahorse", "jellyfish", "octopus"]
	var speed: float = clampf((f.v as Vector3).length(), 0.3, 2.5)
	var tilt: float = 0.0 if upright else clampf(f.v.y / maxf(speed, 0.5), -0.7, 0.7) * 0.7
	var t: float = _clock * (1.6 if f.id in ["manta", "whaleshark", "turtle"] else 4.0) + f.s
	var bob := 0.06 * sin(_clock * 1.8 + f.s) * calm
	var b := Basis(Vector3.UP, f.yaw + 0.1 * sin(t * 2.0) * calm) * Basis(Vector3.RIGHT, -tilt) * Basis(Vector3.BACK, 0.07 * sin(t) * calm)
	var s := Vector3.ONE * w
	if f.id == "jellyfish":
		var k := 0.12 * sin(_clock * 3.0 + f.s) * calm
		s *= Vector3(1.0 + k, 1.0 - k, 1.0 + k)
	elif f.id == "octopus":
		s *= 1.0 + 0.04 * sin(_clock * 2.4 + f.s) * calm
	var grey: bool = f.patient and not game.is_strong()
	put_t(f.id, Transform3D(b.scaled_local(s), f.p + Vector3(0, bob, 0)), Color(t, calm * 0.8, 0.05 if f.id != "jellyfish" else 0.3, 0), Color(0.72, 0.76, 0.84) if grey else Color.WHITE)

## What is round the tank: walls and visitors, or the sea and who lives in it.
func _around(calm: float) -> void:
	var b := box()
	if game.at < 3:
		var far := b.x * 0.5 + 4.6
		var c := Color("7fb8d4") if game.at < 2 else Color("3a68b4")
		for side in 4:
			var out := Vector3(sin(side * PI * 0.5), 0, cos(side * PI * 0.5))
			if out.dot(cam.basis.z) > -0.05:
				continue
			for i in 6:
				var at := out * far + Vector3(out.z, 0, -out.x) * (i - 2.5) * 3.2
				put("wall", at - Vector3(0, 1.7, 0), side * PI * 0.5 + PI, 1.6, Color(0, 0, 0.06, 0), c)
				if i % 2:
					put("poster", at + Vector3(0, 1.6, 0) - out * 0.2, side * PI * 0.5 + PI, 1.7)
			for i in 2:
				put("pot", out * (far - 0.8) + Vector3(out.z, 0, -out.x) * (i * 12.0 - 6.0) - Vector3(0, 1.7, 0), 0.0, 1.8)
		var n := 5 + 2 * game.at
		for i in n:
			var w := _clock * 0.13 * calm * (1.0 if i % 2 else -1.0) + i * TAU / n
			# They stop now and then to look.
			var stop := smoothstep(0.2, 0.5, sin(_clock * 0.35 + i * 1.7))
			var p := Vector3(sin(w) * (b.x * 0.5 + 2.3 + 0.5 * (i % 2)), -1.7, cos(w) * (b.z * 0.5 + 2.6 + 0.4 * (i % 3)))
			if (p - target).dot(cam.basis.z) > 0.6:
				continue
			var walk := atan2(cos(w), -sin(w)) * 1.0 if i % 2 else atan2(-cos(w), sin(w))
			put(GUESTS[i % 5], p + Vector3(0, 0.12 * absf(sin(_clock * 5.0 + i)) * calm * stop, 0), lerp_angle(walk, atan2(-p.x, -p.z), stop), 1.45, Color(_clock * 7.0 + i, calm * (1.0 - stop * 0.7), 0.05, 0))
		return
	# A school of small fish, a whale, and a yellow submarine.
	for s in 3:
		var w := _clock * 0.16 * calm + s * 2.1
		for i in 9:
			var q := w - i * 0.035 - 0.03 * sin(i * 2.0)
			var r := b.x * 0.5 + 3.4 + s + 0.5 * sin(i * 2.4)
			var p := Vector3(sin(q) * r, 1.6 + s * 1.9 + 0.5 * sin(i * 1.7 + _clock), cos(q) * r)
			if not hides(p):
				put("small", p, q + PI * 0.5, 0.75, Color(_clock * 6.0 + i, 1, 0.1, 0), [Color("ffd24a"), Color("ff8ab0"), Color("7ae8d8")][s])
	var u := _clock * 0.06 * calm
	var at := Vector3(sin(u) * 19.0, 6.5 + sin(_clock * 0.4), cos(u) * 19.0)
	if not hides(at):
		put("whale", at, u + PI * 0.5, 7.0, Color(_clock * 0.8, 0.7 * calm, 0, 0), Color("a8c8e8"))
	u = -_clock * 0.1 * calm + 2.5
	at = Vector3(sin(u) * 12.5, 4.0 + 0.5 * sin(_clock * 0.7), cos(u) * 12.5)
	if not hides(at):
		put("sub", at, u - PI * 0.5, 1.9, Color(0, 0, 0.1, 0))

func _over() -> void:
	for f in _fish:
		if f.patient:
			var c := spot(f.p + Vector3(0, _wide(f) * 0.6, 0)) - Vector2(0, 24)
			over.draw_circle(c, 23, Color(0.03, 0.14, 0.22, 0.85))
			var part := game.meals / float(game.patient().get("meals", 1))
			over.draw_arc(c, 18, -PI * 0.5, -PI * 0.5 + TAU * minf(part, 1.0), 32, Color("7ef0a0"), 5.0, true)
			_heart(c + Vector2(0, 1), 9.0, Color("ff7c8a"))

func _heart(c: Vector2, r: float, color: Color) -> void:
	over.draw_circle(c + Vector2(-r * 0.48, -r * 0.3), r * 0.56, color)
	over.draw_circle(c + Vector2(r * 0.48, -r * 0.3), r * 0.56, color)
	over.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.1), c + Vector2(r, -r * 0.1), c + Vector2(0, r)]), color)
