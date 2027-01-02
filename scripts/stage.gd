class_name AquariumStage
extends Control
## The tank on screen: animals that swim to the food you drop, helpers on the sand, spots on the glass.

signal eaten(id: String, where: Vector2)
signal patient_fed(where: Vector2)
signal wiped(where: Vector2)
signal dropped(ok: bool)

const MOST := 9
## Width of each animal as a share of the shorter side of the view, and its speed.
const SHAPE := {"goldfish": [0.15, 90], "guppy": [0.1, 120], "angelfish": [0.16, 70], "clownfish": [0.11, 110], "seahorse": [0.14, 40], "tang": [0.15, 110],
	"pufferfish": [0.16, 60], "jellyfish": [0.18, 35], "octopus": [0.22, 55], "turtle": [0.25, 65], "manta": [0.36, 80], "whaleshark": [0.5, 60]}
const SPOTS := [Vector2(0.12, 0.34), Vector2(0.86, 0.4), Vector2(0.31, 0.62), Vector2(0.68, 0.28), Vector2(0.5, 0.48), Vector2(0.9, 0.66), Vector2(0.1, 0.6), Vector2(0.38, 0.32), Vector2(0.74, 0.58), Vector2(0.58, 0.68)]
var game: AquariumGame
var font: Font
var _back := {}
var _art := {}
var _help := {}
var _time := 0.0
var _fish: Array = []
var _food: Array = []
var _float: Array = []
var _bubbles: Array = []
var _gone := {}
var _tank := -1
var _leaving := {}
var _breath: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for n in ["bowl", "reef", "ocean"]:
		_back[n] = load("res://assets/places/%s.webp" % n)
	for a in game.cfg.animals:
		_art[a.id] = load("res://assets/animals/%s.webp" % a.id)
	for h in game.cfg.helpers:
		_help[h.id] = load("res://assets/things/%s.webp" % h.id)
	for i in 14:
		_bubbles.append([randf(), randf(), randf_range(0.03, 0.09), randf_range(2.5, 7.0)])

func unit() -> float:
	return minf(size.x, size.y)

func sand() -> float:
	return size.y - 78.0

func _add(id: String, patient: bool) -> void:
	_fish.append({"id": id, "patient": patient, "p": Vector2(randf_range(0.15, 0.85) * size.x, randf_range(0.3, 0.72) * size.y), "v": Vector2.ZERO, "to": Vector2.ZERO, "wait": 0.0, "face": 1.0 if randf() < 0.5 else -1.0, "k": randf_range(0.9, 1.08), "s": randf() * TAU, "bite": 0.0, "born": 0.0, "food": {}})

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

func say(at: Vector2, text: String, color := Color.WHITE) -> void:
	_float.append({"p": at, "text": text, "c": color, "t": 0.0})

func farewell(id: String) -> void:
	if BT.motion():
		_leaving = {"id": id, "t": 0.0}

func _process(delta: float) -> void:
	_time += delta
	sync()
	for f in _food:
		f.t += delta
		f.p.y = minf(f.p.y + delta * 62.0, sand() + 20.0)
		f.p.x += sin(_time * 3.0 + f.s) * delta * 14.0
		if f.t > 11.0 and not f.gone:
			f.gone = true
			game.leftover()
	_food = _food.filter(func(f: Dictionary) -> bool: return not f.gone)
	_share_food()
	for f in _fish:
		_swim(f, delta)
	for f in _float:
		f.t += delta
	for b in _breath:
		b.t += delta
		b.p += Vector2(sin(_time * 5.0 + b.r * 9.0) * 16.0, -95.0) * delta
	_breath = _breath.filter(func(b: Dictionary) -> bool: return b.t < 2.4)
	_float = _float.filter(func(f: Dictionary) -> bool: return f.t < 1.1)
	for k in _gone.keys():
		_gone[k] -= delta
		if _gone[k] <= 0.0:
			_gone.erase(k)
	if not _leaving.is_empty():
		_leaving.t += delta
		if _leaving.t > 3.0:
			_leaving = {}
	queue_redraw()

func _wide(f: Dictionary) -> float:
	return unit() * float(SHAPE[f.id][0]) * f.k

## The two nearest animals go for each flake, so the rest keep their place.
func _share_food() -> void:
	for f in _fish:
		f.food = {}
	for c in _food:
		var free := _fish.filter(func(f: Dictionary) -> bool: return f.food.is_empty() and (not f.patient or game.patient_eats()))
		free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _reach(a, c.p) < _reach(b, c.p))
		for f in free.slice(0, 2):
			f.food = c

func _reach(f: Dictionary, p: Vector2) -> float:
	return (f.p as Vector2).distance_to(p) * (0.4 if f.patient else 1.0)

func _swim(f: Dictionary, delta: float) -> void:
	f.born += delta
	f.bite = maxf(f.bite - delta * 2.5, 0.0)
	if BT.motion() and randf() < delta * (3.0 if f.bite > 0.0 else 0.12):
		_breath.append({"p": f.p - Vector2(signf(f.face) * _wide(f) * 0.4, 0), "t": 0.0, "r": randf_range(3.0, 7.0)})
	f.wait -= delta
	var target: Dictionary = f.food
	if not target.is_empty() and target.gone:
		target = {}
	var top := size.y * 0.3
	if f.wait <= 0.0 or f.to == Vector2.ZERO:
		f.wait = randf_range(3.0, 7.0)
		f.to = Vector2(randf_range(0.1, 0.9) * size.x, randf_range(top, sand() - 40.0))
	var speed: float = SHAPE[f.id][1] * (1.0 if target.is_empty() else 2.6)
	var goal: Vector2 = f.to if target.is_empty() else target.p
	var way: Vector2 = goal - f.p
	var mouth := _wide(f) * 0.42 + 16.0
	if not target.is_empty() and way.length() < mouth:
		target.gone = true
		f.bite = 1.0
		if f.patient:
			if game.feed_patient():
				patient_fed.emit(f.p)
		else:
			eaten.emit(f.id, f.p)
	var want := way.normalized() * speed if way.length() > 14.0 else Vector2.ZERO
	if target.is_empty():
		for o in _fish:
			var gap: Vector2 = f.p - o.p
			var room := (_wide(f) + _wide(o)) * 0.5
			if o != f and gap.length() < room:
				want += (gap / maxf(gap.length(), 1.0)) * (1.0 - gap.length() / room) * 90.0
	f.v = (f.v as Vector2).lerp(want, 1.0 - exp(-delta * 1.8))
	f.p += f.v * delta
	f.p = (f.p as Vector2).clamp(Vector2(20, top * 0.7), Vector2(maxf(size.x - 20, 21), maxf(sand(), top)))
	if absf(f.v.x) > 7.0:
		f.face = move_toward(f.face, -signf(f.v.x), delta * 5.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		touch(event.position)

func touch(p: Vector2) -> void:
	for i in _spots():
		if not _gone.has(i) and p.distance_to(SPOTS[i] * size) < unit() * 0.075:
			_gone[i] = 9.0
			game.wipe()
			wiped.emit(SPOTS[i] * size)
			return
	feed(p)

## Keyboard play.
func wipe_next() -> void:
	for i in _spots():
		if not _gone.has(i):
			touch(SPOTS[i] * size)
			return

func feed(p: Vector2) -> void:
	var fine := game.drop_food()
	if fine:
		_food.append({"p": Vector2(clampf(p.x, 30, size.x - 30), clampf(p.y, size.y * 0.2, sand() - 30)), "t": 0.0, "s": randf() * TAU, "gone": false})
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
	feed(who.p + Vector2(randf_range(-90, 90), -110))

func _spots() -> int:
	return clampi(floori((96.0 - float(game.tanks[game.at].water)) / 8.0), 0, SPOTS.size())

func _draw() -> void:
	var t: Texture2D = _back[game.cfg.tanks[game.at].scene]
	var k := maxf(size.x / t.get_width(), size.y / t.get_height())
	var ts := t.get_size() * k
	draw_texture_rect(t, Rect2(Vector2((size.x - ts.x) * 0.5, size.y - ts.y), ts), false)
	_floor()
	for b in _bubbles:
		if BT.motion():
			var y := 1.0 - fmod(b[1] + _time * b[2], 1.0)
			draw_arc(Vector2((b[0] + 0.008 * sin(_time * 2.0 + b[0] * 20.0)) * size.x, y * sand()), b[3], 0, TAU, 20, Color(1, 1, 1, 0.45), 1.8, true)
	var order := _fish.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return SHAPE[a.id][0] > SHAPE[b.id][0])
	for f in order:
		_animal(f)
	for b in _breath:
		draw_circle(b.p, b.r, Color(0.8, 0.95, 1.0, 0.18 * (1.0 - b.t / 2.4)))
		draw_arc(b.p, b.r, 0, TAU, 16, Color(1, 1, 1, 0.7 * (1.0 - b.t / 2.4)), 1.8, true)
	for c in _food:
		draw_set_transform(c.p, _time + c.s, Vector2.ONE)
		draw_rect(Rect2(-8, -6, 16, 12), Color("7a2c0c"))
		draw_rect(Rect2(-6, -4, 12, 8), Color("ff9a2e"))
		draw_set_transform(Vector2.ZERO)
	if not _leaving.is_empty():
		var q: float = _leaving.t / 3.0
		var w := unit() * 0.4 * (1.0 - q * 0.5)
		draw_texture_rect(_art[_leaving.id], Rect2(Vector2(size.x * (0.5 - q * 0.7), size.y * (0.5 - q * 0.35)) - Vector2.ONE * w * 0.5, Vector2.ONE * w), false, Color(1, 1, 1, 1.0 - q * q))
	var dirt := 1.0 - float(game.tanks[game.at].water) / 100.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.44, 0.08, dirt * 0.42))
	for i in _spots():
		if not _gone.has(i):
			var c: Vector2 = SPOTS[i] * size
			for j in 5:
				draw_circle(c + Vector2(cos(j * 1.9 + i), sin(j * 2.3 + i)) * unit() * 0.022 * (1 + j % 2), unit() * (0.018 + 0.006 * (j % 3)), Color(0.33, 0.5, 0.12, 0.62))
	for f in _float:
		var a: float = 1.0 - smoothstep(0.6, 1.1, f.t)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		var p: Vector2 = f.p - Vector2(w * 0.5, 30.0 + f.t * 70.0)
		p.x = clampf(p.x, 10.0, maxf(size.x - w - 10.0, 10.0))
		draw_string_outline(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 11, Color(0.02, 0.14, 0.24, a))
		draw_string(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(f.c, a))

## Helpers stand on the sand, spread from the sides to the middle.
func _floor() -> void:
	var all := []
	for h in game.cfg.helpers:
		for i in mini(int(game.tanks[game.at].helpers.get(h.id, 0)), 4):
			all.append([h.id, i])
	for i in all.size():
		var id: String = all[i][0]
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := 0.5 + side * (0.42 - 0.72 * floorf(i / 2.0) / maxf(all.size(), 5.0))
		var w := unit() * float({"snail": 0.1, "shrimp": 0.11, "starfish": 0.1, "arch": 0.3}.get(id, 0.2))
		var at := Vector2(x * size.x, sand() + 18.0 + (i % 3) * 12.0)
		if id in ["snail", "shrimp"] and BT.motion():
			at.x += sin(_time * 0.25 + i) * size.x * 0.05
		var bow := w * 0.06 * sin(_time * 1.4 + i * 1.3) if BT.motion() and not id in ["snail", "shrimp", "starfish", "arch"] else 0.0
		BTLively.bend(self, _help[id], Rect2(at - Vector2(w * 0.5, w * 0.96), Vector2(w, w)), func(u: float) -> float: return bow * (1.0 - u) * (1.0 + sin(_time * 2.0 + u * 5.0) * 0.5))

func _animal(f: Dictionary) -> void:
	var w: float = _wide(f) * (1.0 + 0.14 * f.bite) * minf(f.born * 3.0 + 0.2, 1.0)
	var upright: bool = f.id in ["seahorse", "jellyfish", "octopus"]
	var sway := sin(_time * (2.0 if upright else 4.0) + f.s)
	var tilt: float = 0.05 * sway if upright else clampf(f.v.y / 160.0, -0.4, 0.4) * signf(-f.face)
	var squash := Vector2(1.0, 1.0 + 0.05 * sway) if f.id == "jellyfish" else Vector2(1.0 + 0.03 * sway, 1.0)
	if not BT.motion():
		tilt = 0.0
		squash = Vector2.ONE
	var face: float = f.face if absf(f.face) > 0.18 else 0.18
	draw_set_transform(f.p + Vector2(0, sway * 3.0 if BT.motion() else 0.0), tilt, Vector2(face, 1.0) * squash)
	# Fish swim with the tail, and the soft ones with everything that hangs down.
	var speed := clampf((f.v as Vector2).length() / 90.0, 0.35, 2.0)
	var beat: float = _time * (5.0 + 3.0 * speed) + f.s
	var deep: float = w * (0.05 if upright else 0.035 + 0.03 * speed) * (1.0 if BT.motion() else 0.0)
	var from := 0.35 if upright else 0.3
	BTLively.bend(self, _art[f.id], Rect2(-Vector2.ONE * w * 0.5, Vector2.ONE * w), func(u: float) -> float:
		var k := maxf(u - from, 0.0) / (1.0 - from)
		return sin(beat * (0.5 if upright else 1.0) - u * 4.0) * deep * k * (1.0 + k), Color(0.8, 0.84, 0.92) if f.patient and not game.is_strong() else Color.WHITE, not upright, 10)
	draw_set_transform(Vector2.ZERO)
	if f.patient:
		var c: Vector2 = f.p - Vector2(0, w * 0.5 + 24.0)
		draw_circle(c, 23, Color(0.03, 0.14, 0.22, 0.85))
		var part := game.meals / float(game.patient().get("meals", 1))
		draw_arc(c, 18, -PI * 0.5, -PI * 0.5 + TAU * minf(part, 1.0), 32, Color("7ef0a0"), 5.0, true)
		_heart(c + Vector2(0, 1), 9.0, Color("ff7c8a"))

func _heart(c: Vector2, r: float, color: Color) -> void:
	draw_circle(c + Vector2(-r * 0.48, -r * 0.3), r * 0.56, color)
	draw_circle(c + Vector2(r * 0.48, -r * 0.3), r * 0.56, color)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.1), c + Vector2(r, -r * 0.1), c + Vector2(0, r)]), color)
