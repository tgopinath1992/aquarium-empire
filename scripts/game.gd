class_name AquariumGame
## All rules of Aquarium Empire. No drawing and no input here, so tests can play it.
## Every tank is its own small ecosystem: animals make waste, helpers clean it, both need space.

signal achievement(id: String)

const SAVE_VERSION := 1
var cfg: Dictionary
var wallet := BTWallet.new()
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
## One for each open tank: {"animals": {id: n}, "helpers": {id: n}, "water": 0 to 100}
var tanks: Array = []
## The tank on screen.
var at := 0
var food := 8.0
var released := 0
var meals := 0
var _animal := {}
var _helper := {}

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	for a in cfg.animals:
		_animal[a.id] = a
	for h in cfg.helpers:
		_helper[h.id] = h
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))
	tanks = [_empty()]
	tanks[0].animals["goldfish"] = 1

func _empty() -> Dictionary:
	return {"animals": {}, "helpers": {}, "water": 100.0}

func animal(id: String) -> Dictionary:
	return _animal[id]

func helper(id: String) -> Dictionary:
	return _helper[id]

func used(t: int) -> int:
	var n := 0
	for a in tanks[t].animals:
		n += int(_animal[a].size) * int(tanks[t].animals[a])
	for h in tanks[t].helpers:
		n += int(_helper[h].size) * int(tanks[t].helpers[h])
	return n

func space(t: int) -> int:
	return int(cfg.tanks[t].space)

func waste(t: int) -> float:
	var n := 0.0
	for a in tanks[t].animals:
		n += float(_animal[a].size) * 0.5 * int(tanks[t].animals[a])
	return n

func cleaning(t: int) -> float:
	var n := 0.4
	for h in tanks[t].helpers:
		n += float(_helper[h].clean) * int(tanks[t].helpers[h])
	return n * (1.0 + 0.15 * upgrades.level("filter"))

## Where the water settles by itself.
func settles(t: int) -> float:
	return clampf(cleaning(t) / maxf(waste(t), 0.01), 0.1, 1.0) * 100.0

func beauty(t: int) -> float:
	var n := 1.0
	for h in tanks[t].helpers:
		n += float(_helper[h].beauty) * int(tanks[t].helpers[h])
	return n

func kinds() -> int:
	var k := {}
	for t in tanks:
		for a in t.animals:
			k[a] = true
	return k.size()

func bonus() -> float:
	return (1.0 + 0.25 * upgrades.level("ticket")) * (1.0 + 0.01 * upgrades.level("pearl") * kinds()) * (1.0 + 0.1 * released)

func view_pay(t: int) -> float:
	return 0.3 + 0.7 * float(tanks[t].water) / 100.0

func tank_rate(t: int) -> float:
	var n := 0.0
	for a in tanks[t].animals:
		n += float(_animal[a].pay) * int(tanks[t].animals[a])
	return n * beauty(t) * view_pay(t) * bonus()

func rate() -> float:
	var n := 0.0
	for t in tanks.size():
		n += tank_rate(t)
	return n

func count(id: String) -> int:
	var n := 0
	for t in tanks:
		n += int(t.animals.get(id, 0))
	return n

func animal_cost(id: String) -> float:
	return floorf(float(_animal[id].base_cost) * pow(float(_animal[id].growth), count(id)))

func helper_cost(id: String) -> float:
	return floorf(float(_helper[id].cost) * float(cfg.tanks[at].costs) * pow(1.28, int(tanks[at].helpers.get(id, 0))))

func lives_here(d: Dictionary) -> bool:
	return d.tanks.any(func(t: float) -> bool: return int(t) == at)

func fits(d: Dictionary) -> bool:
	return lives_here(d) and used(at) + int(d.size) <= space(at)

func add_animal(id: String) -> bool:
	if not fits(_animal[id]) or not wallet.spend({"coins": animal_cost(id)}):
		return false
	tanks[at].animals[id] = int(tanks[at].animals.get(id, 0)) + 1
	stats.raise_to("kinds", kinds())
	return true

func add_helper(id: String) -> bool:
	if not fits(_helper[id]) or not wallet.spend({"coins": helper_cost(id)}):
		return false
	tanks[at].helpers[id] = int(tanks[at].helpers.get(id, 0)) + 1
	return true

func jar() -> int:
	return 8 + 2 * upgrades.level("jar")

func drop_food() -> bool:
	if food < 1.0:
		return false
	food -= 1.0
	return true

func meal_pay(id: String) -> float:
	return float(_animal[id].pay) * (6.0 + 1.5 * upgrades.level("jar")) * view_pay(at) * bonus()

func eat(id: String) -> float:
	var v := meal_pay(id)
	wallet.add("coins", v)
	stats.add("fed")
	return v

## Food nobody ate clouds the water.
func leftover() -> void:
	tanks[at].water = maxf(float(tanks[at].water) - 2.0, 0.0)

func wipe() -> void:
	tanks[at].water = minf(float(tanks[at].water) + 5.0, 100.0)
	stats.add("wiped")

## The animal being nursed now, or an empty dictionary.
func patient() -> Dictionary:
	if released >= cfg.rescues.size() or int(cfg.rescues[released].tank) >= tanks.size():
		return {}
	return cfg.rescues[released]

func patient_here() -> bool:
	return not patient().is_empty() and int(patient().tank) == at

func patient_eats() -> bool:
	return patient_here() and not is_strong() and float(tanks[at].water) >= float(cfg.rescue_water)

func feed_patient() -> bool:
	if not patient_eats():
		return false
	meals += 1
	stats.add("fed")
	return true

func is_strong() -> bool:
	return not patient().is_empty() and meals >= int(patient().meals)

func release() -> bool:
	if not is_strong():
		return false
	released += 1
	meals = 0
	stats.raise_to("released", released)
	return true

func can_open() -> bool:
	return tanks.size() < cfg.tanks.size()

func open_tank() -> bool:
	if not can_open() or not wallet.spend({"coins": float(cfg.tanks[tanks.size()].cost)}):
		return false
	tanks.append(_empty())
	at = tanks.size() - 1
	# The first resident comes with the tank.
	for a in cfg.animals:
		if int(a.tanks[0]) == at:
			tanks[at].animals[a.id] = 1
			break
	stats.raise_to("tank", at)
	stats.raise_to("kinds", kinds())
	return true

func tick(delta: float) -> void:
	for i in tanks.size():
		tanks[i].water = move_toward(float(tanks[i].water), settles(i), delta * 0.9)
	wallet.add("coins", rate() * delta)
	food = minf(food + delta * 0.55, jar())
	if float(tanks[at].water) >= 90.0:
		stats.add("clear", delta)
	achievements.check(stats)

func apply_offline(seconds: float) -> float:
	for i in tanks.size():
		tanks[i].water = settles(i)
	food = jar()
	var v := rate() * seconds * 0.5
	wallet.add("coins", v)
	return v

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values.duplicate(), "done": achievements.done.duplicate(), "tanks": tanks.duplicate(true), "at": at, "released": released, "meals": meals, "food": food}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = float(d.stats[k])
	achievements.from_dict(d.get("done", {}))
	var read := []
	for t in d.get("tanks", []):
		if read.size() == cfg.tanks.size() or not t is Dictionary:
			break
		var e := _empty()
		for a in t.get("animals", {}):
			if _animal.has(a) and _animal[a].tanks.has(float(read.size())):
				e.animals[a] = clampi(int(t.animals[a]), 1, 99)
		for h in t.get("helpers", {}):
			if _helper.has(h) and _helper[h].tanks.has(float(read.size())):
				e.helpers[h] = clampi(int(t.helpers[h]), 1, 99)
		e.water = clampf(float(t.get("water", 100.0)), 0.0, 100.0)
		read.append(e)
	if not read.is_empty():
		tanks = read
	at = clampi(int(d.get("at", 0)), 0, tanks.size() - 1)
	released = clampi(int(d.get("released", 0)), 0, cfg.rescues.size())
	meals = maxi(int(d.get("meals", 0)), 0)
	food = clampf(float(d.get("food", 8.0)), 0.0, jar())
