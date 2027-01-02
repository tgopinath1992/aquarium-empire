extends BTTest

func test_space_and_homes() -> void:
	var g := AquariumGame.new()
	g.wallet.add("coins", 1e9)
	ok(not g.add_animal("clownfish"), "sea fish cannot live in fresh water")
	for i in 30:
		g.add_animal("goldfish")
	ok(g.used(0) <= g.space(0), "a tank is never overfull")
	ok(not g.add_helper("snail"), "a full tank has no room for helpers")

func test_balance() -> void:
	var g := AquariumGame.new()
	g.wallet.add("coins", 1e9)
	for i in 4:
		g.add_animal("goldfish")
	ok(g.settles(0) < 20.0, "only fish: the water turns cloudy")
	var dirty := g.tank_rate(0)
	for i in 200:
		g.tick(1.0)
	ok(g.tank_rate(0) < dirty * 0.6, "and visitors pay less")
	g.add_helper("snail")
	g.add_helper("plant")
	for i in 200:
		g.tick(1.0)
	ok(g.tanks[0].water > 60.0, "helpers clear it again")

func test_food() -> void:
	var g := AquariumGame.new()
	var n := 0
	while g.drop_food():
		n += 1
	eq(n, 8, "the jar runs out")
	ok(g.eat("goldfish") > 0.0, "a meal pays")
	var w: float = g.tanks[0].water
	g.leftover()
	ok(g.tanks[0].water < w, "leftovers cloud the water")
	g.wipe()
	near(g.tanks[0].water, 100.0)

func test_rescue() -> void:
	var g := AquariumGame.new()
	ok(g.patient().is_empty(), "no patient at the start")
	g.wallet.add("coins", 1e9)
	g.open_tank()
	g.open_tank()
	eq(g.patient().id, "seahorse")
	g.tanks[2].water = 20.0
	ok(not g.feed_patient(), "it will not eat in cloudy water")
	g.tanks[2].water = 100.0
	for i in int(g.patient().meals):
		ok(g.feed_patient(), "meal")
	ok(not g.feed_patient(), "then it has had enough")
	var b := g.bonus()
	ok(g.release(), "and goes home")
	ok(g.bonus() > b, "which helps for good")
	eq(g.patient().id, "pufferfish")

func test_save() -> void:
	var g := AquariumGame.new()
	g.wallet.add("coins", 1e5)
	g.open_tank()
	g.add_animal("angelfish")
	g.add_helper("snail")
	g.meals = 3
	var h := AquariumGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.tanks.size(), 2)
	eq(h.count("angelfish"), 2)
	eq(int(h.tanks[1].helpers.snail), 1)
	eq(h.meals, 3)
	var odd := AquariumGame.new()
	odd.from_dict({"at": 9, "released": 80, "tanks": [{"animals": {"whaleshark": 4, "goldfish": 2, "cat": 1}, "water": -4}, {}, {}, {}, {}, {}, {}]})
	eq(odd.tanks.size(), 5)
	eq(odd.at, 4)
	eq(odd.tanks[0].animals.size(), 1, "animals that do not belong are dropped")
	ok(odd.patient().is_empty(), "all released")

## Keeps the water in balance, feeds about every two seconds, and saves up for the next tank.
func _play(careful: bool, limit: float) -> Array:
	var g := AquariumGame.new()
	var marks := []
	var t := 0.0
	var wait := 0.0
	while t < limit and not (g.released == 6 and g.tanks.size() == 5):
		t += 0.5
		wait += 0.5
		g.tick(0.5)
		if wait >= 2.0 and g.drop_food():
			wait = 0.0
			if not g.feed_patient():
				var ids: Array = g.tanks[g.at].animals.keys()
				g.eat(ids[randi() % ids.size()])
		var goal: float = float(g.cfg.tanks[g.tanks.size()].cost) if g.can_open() else 2e7
		for u in g.cfg.upgrades:
			if not g.upgrades.is_maxed(u.id) and g.upgrades.next_cost(u.id) < goal * 0.25:
				g.upgrades.buy(u.id, g.wallet)
		if careful and g.cleaning(g.at) < g.waste(g.at):
			var h := "snail" if g.at < 2 else "shrimp"
			if g.fits(g.helper(h)):
				g.add_helper(h)
		else:
			for i in range(g.cfg.animals.size() - 1, -1, -1):
				var a: Dictionary = g.cfg.animals[i]
				if g.fits(a) and g.animal_cost(a.id) < goal * 0.3 and g.add_animal(a.id):
					break
		if g.release() or g.open_tank():
			marks.append(snappedf(t / 60.0, 0.1))
	return marks

func test_pacing() -> void:
	seed(3)
	var m := _play(true, 7200.0)
	print("     tanks and releases at minutes: ", m)
	eq(m.size(), 10, "reaches the end")
	if m.size() == 10:
		ok(m[0] > 1.0 and m[0] < 7.0, "second tank at %.1f" % m[0])
		ok(m[-1] > 25.0 and m[-1] < 75.0, "end at %.1f" % m[-1])
		for i in range(1, 10):
			ok(m[i] - m[i - 1] < 15.0, "no long wait before step %d" % (i + 1))
	var dirty := _play(false, 7200.0)
	print("     without helpers: ", dirty)
	ok(dirty.size() < 10 or dirty[-1] > m[-1] * 1.15, "a cloudy aquarium is slower")
