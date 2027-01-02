extends BTShell
## Screen and controls of Aquarium Empire.

const UP_ART := {"jar": "jar", "filter": "filter", "ticket": "ticket", "pearl": "pearl"}
var game: AquariumGame
var view: AquariumStage
var _money: PanelContainer
var _coins: Label
var _rate: Label
var _where: PanelContainer
var _name: Label
var _water: Label
var _bar: ProgressBar
var _foot: PanelContainer
var _food: Label
var _hint: Label
var _prev: Button
var _next: Button

func _ready() -> void:
	tabs = ["animals", "water", "tanks", "ocean", "more"]
	tab_icons = {"animals": "animals/clownfish.webp", "water": "things/plant.webp", "tanks": "things/ticket.webp", "ocean": "animals/turtle.webp", "more": "things/pearl.webp"}
	save_name = "aquarium_empire"
	save_version = AquariumGame.SAVE_VERSION
	stage_share = 0.53
	lively = true
	gift_icon = "things/pearl.webp"
	goal_defs = [{"stat": "fed", "step": 12, "growth": 1.4}, {"stat": "buys", "step": 3, "growth": 1.25}, {"stat": "wiped", "step": 3, "growth": 1.3}, {"stat": "released", "step": 1, "top": 6}]
	colors.merge({"paper": Color("d8eef3"), "card": Color("f8feff"), "ink": Color("0c2d3f"), "soft": Color("3f6475"), "line": Color("aed6e0"), "accent": Color("0a7390"), "good": Color("187350"), "night": Color("06202f")}, true)
	for s in ["drop", "eat", "wipe", "buy", "good", "no"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("air", "res://audio/air.wav")
	start()
	BT.audio.music("air")

func _new_game() -> void:
	game = AquariumGame.new()
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

func _make_stage() -> Control:
	view = AquariumStage.new()
	view.game = game
	view.font = heading
	view.eaten.connect(func(id: String, p: Vector3) -> void:
		view.say(p, "+" + BTNumber.short(game.eat(id)), Color("ffe08a"))
		fly_coins(view.spot(p), 1)
		BT.audio.play("eat", randf_range(0.9, 1.2), 0.6))
	view.patient_fed.connect(func(p: Vector3) -> void:
		view.say(p, "%d/%d" % [game.meals, int(game.patient().meals)], Color("a8ffc4"))
		BT.audio.play("eat", 1.35, 0.7)
		if game.is_strong():
			BT.audio.play("good")
			toast(BT.t("ocean.ready"))
			if tab == "ocean":
				open_tab("ocean"))
	view.wiped.connect(func(_p: Vector3) -> void:
		BT.audio.play("wipe", randf_range(0.95, 1.1), 0.7)
		BT.haptics.pulse(8))
	view.dropped.connect(func(fine: bool) -> void:
		if fine:
			BT.audio.play("drop", randf_range(0.9, 1.1), 0.5)
			BT.haptics.pulse(4))
	return view

func _worth() -> float:
	return maxf(game.rate(), 0.5)

## The keeper: clean water first, then food, then new friends.
func _auto() -> void:
	if view.spots() > 1:
		view.wipe_next()
	elif game.food >= 4.0 and randf() < 0.6:
		view.feed_one()
	var coins := game.wallet.get_amount("coins")
	var bought := false
	# A helper when the water would not stay clear, or else the best animal that fits.
	var dull := game.settles(game.at) < 80.0
	for d in (game.cfg.helpers if dull else game.cfg.animals):
		if not game.lives_here(d) or not game.fits(d):
			continue
		if dull and game.helper_cost(d.id) <= coins * 0.5:
			bought = game.add_helper(d.id)
		elif not dull and game.animal_cost(d.id) <= coins * 0.35:
			bought = game.add_animal(d.id)
		if bought:
			break
	if not bought:
		bought = auto_buy(game.upgrades, 0.25)
	if bought:
		game.stats.add("buys")
		BT.audio.play("buy", 1.0, 0.3)

func _big() -> Callable:
	return _release if game.is_strong() else (_open if game.can_open() and game.wallet.get_amount("coins") >= float(game.cfg.tanks[game.tanks.size()].cost) else Callable())

func _arrow(text: String, label: String, step: int) -> Button:
	var b := BTUI.button(text, Color(col("night"), 0.82), Color.WHITE, 34)
	b.custom_minimum_size = Vector2(72, 72)
	b.accessibility_name = BT.t(label)
	b.pressed.connect(func() -> void: _visit(wrapi(game.at + step, 0, game.tanks.size())))
	hud.add_child(b)
	return b

func _visit(i: int) -> void:
	game.at = i
	open_tab(tab)

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	_money.add_child(v)
	_coins = title("0", 38, Color("ffe08a"))
	v.add_child(_coins)
	_rate = BTUI.label("", 20, Color("cfeaf2"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", 0)
	_where.add_child(w)
	_name = title("", 27, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_name)
	_water = BTUI.label("", 20, Color("cfeaf2"))
	_water.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_water)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(220, 14)
	_bar.add_theme_stylebox_override("background", BTUI.box(Color(1, 1, 1, 0.2), 7, 0))
	w.add_child(_bar)
	_foot = dark_panel(8)
	hud.add_child(_foot)
	var h := HBoxContainer.new()
	_foot.add_child(h)
	h.add_child(BTUI.icon(load("res://assets/things/jar.webp"), 42))
	_food = title("", 24, Color.WHITE)
	h.add_child(_food)
	_hint = title("", 25, Color("fff2b8"))
	_hint.add_theme_color_override("font_outline_color", col("night"))
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_hint)
	_prev = _arrow("‹", "hud.prev", -1)
	_next = _arrow("›", "hud.next", 1)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_hint.position = Vector2(20, 128 + inset)
	_hint.size = Vector2(hud.size.x - 40, 40)
	_prev.position = Vector2(14, hud.size.y - 112)
	_next.position = Vector2(hud.size.x - 86, hud.size.y - 112)

func _tick(delta: float) -> void:
	game.tick(delta)

func _update() -> void:
	air.kind = "bubbles"
	air.rays = 0.75
	var own := game.wallet.get_amount("coins")
	_coins.text = BTNumber.short(own)
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.rate())})
	_money.reset_size()
	var water: float = game.tanks[game.at].water
	_name.text = BT.t("tank." + game.cfg.tanks[game.at].id)
	_water.text = BT.t("hud.water", {"n": roundi(water)})
	_bar.value = water
	_bar.add_theme_stylebox_override("fill", BTUI.box(Color("e07a2e") if water < 40 else (Color("e6c93a") if water < 70 else Color("58d3e8")), 7, 0))
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	_food.text = BT.t("hud.food", {"a": floori(game.food), "b": game.jar()})
	_foot.reset_size()
	_foot.position = Vector2((hud.size.x - _foot.size.x) * 0.5, hud.size.y - 102)
	_prev.visible = game.tanks.size() > 1
	_next.visible = _prev.visible
	_hint.text = BT.t("hud.hint") if game.stats.value("fed") < 3 else (BT.t("hud.hint2") if water < 80 and game.stats.value("wiped") < 3 else (BT.t("hud.empty") if game.food < 1.0 else ""))
	badge("animals", game.cfg.animals.any(func(a: Dictionary) -> bool: return game.fits(a) and own >= game.animal_cost(a.id)))
	badge("water", game.cleaning(game.at) < game.waste(game.at) * 0.95)
	badge("tanks", (game.can_open() and own >= float(game.cfg.tanks[game.tanks.size()].cost)) or game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and own >= game.upgrades.next_cost(u.id)))
	badge("ocean", game.is_strong())

func _fill_tab(id: String) -> void:
	match id:
		"animals": _tab_animals()
		"water": _tab_water()
		"tanks": _tab_tanks()
		"ocean": _tab_ocean()
		"more": _tab_more()

func _space() -> void:
	var l := title("", 25, col("ink"))
	list.add_child(l)
	live.append(func() -> void:
		l.text = BT.t("space", {"a": game.used(game.at), "b": game.space(game.at)}) + ("  " + BT.t("space.full") if game.used(game.at) >= game.space(game.at) else ""))

func _tab_animals() -> void:
	_space()
	for a in game.cfg.animals:
		if not game.lives_here(a):
			continue
		var id: String = a.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/animals/%s.webp" % id), 92))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			var first := game.count(id) == 0
			if game.add_animal(id):
				BT.audio.play("buy")
				bounce(b)
				if first:
					popup(load("res://assets/animals/%s.webp" % id), BT.t("animal.fact"), BT.t("animal." + id), BT.t("animal.%s.fact" % id)))
		live.append(func() -> void:
			w[0].text = "%s · %d" % [BT.t("animal." + id), int(game.tanks[game.at].animals.get(id, 0))]
			w[1].text = BT.t("animal.info", {"n": BTNumber.short(float(a.pay) * game.beauty(game.at) * game.view_pay(game.at) * game.bonus()), "s": int(a.size)})
			b.text = BTNumber.short(game.animal_cost(id))
			b.disabled = not game.fits(a) or game.wallet.get_amount("coins") < game.animal_cost(id))

func _tab_water() -> void:
	_space()
	var s := BTUI.label("", 22, col("ink"), true)
	list.add_child(s)
	live.append(func() -> void:
		s.text = BT.t("water.balance", {"a": str(snappedf(game.waste(game.at), 0.1)), "b": str(snappedf(game.cleaning(game.at), 0.1))}) + "\n" + BT.t("water.good" if game.cleaning(game.at) >= game.waste(game.at) else "water.bad"))
	for d in game.cfg.helpers:
		if not game.lives_here(d):
			continue
		var id: String = d.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/things/%s.webp" % id), 88))
		var w := words(h, "")
		var b := side_button(h, "", col("good"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			if game.add_helper(id):
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			w[0].text = "%s · %d" % [BT.t("help." + id), int(game.tanks[game.at].helpers.get(id, 0))]
			var bits := [BT.t("help.%s.info" % id)]
			if float(d.clean) > 0.0:
				bits.append(BT.t("help.clean", {"n": str(snappedf(float(d.clean), 0.1)).trim_suffix(".0")}))
			if float(d.beauty) > 0.0:
				bits.append(BT.t("help.beauty", {"n": roundi(float(d.beauty) * 100)}))
			bits.append(BT.t("help.size", {"s": int(d.size)}))
			w[1].text = " ".join(bits)
			b.text = BTNumber.short(game.helper_cost(id))
			b.disabled = not game.fits(d) or game.wallet.get_amount("coins") < game.helper_cost(id))
	list.add_child(BTUI.label(BT.t("water.info"), 21, col("soft"), true))

func _names(t: int) -> String:
	var n := []
	for a in game.cfg.animals:
		if int(a.tanks[0]) == t:
			n.append(BT.t("animal." + a.id).to_lower())
	return ", ".join(n)

func _tab_tanks() -> void:
	if game.can_open():
		var n: Dictionary = game.cfg.tanks[game.tanks.size()]
		var h := card()
		words(h, BT.t("tank.next", {"n": BT.t("tank." + n.id)}), BT.t("tank.next.info", {"s": int(n.space), "a": _names(game.tanks.size())}))
		var b := side_button(h, BTNumber.short(n.cost), col("good"), _open)
		live.append(func() -> void: b.disabled = game.wallet.get_amount("coins") < float(n.cost))
	list.add_child(title(BT.t("tank.more"), 25, col("ink")))
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/things/%s.webp" % UP_ART[id]), 84))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			if game.upgrades.buy(id, game.wallet):
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var n := game.upgrades.level(id)
			var full := game.upgrades.is_maxed(id)
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": n})]
			w[1].text = BT.t("up.%s.info" % id, {"n": {"jar": game.jar(), "filter": n * 15, "ticket": n * 25, "pearl": n}[id]})
			b.text = BT.t("ui.max") if full else BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = full or game.wallet.get_amount("coins") < game.upgrades.next_cost(id))
	list.add_child(title(BT.t("tab.tanks"), 25, col("ink")))
	for i in range(game.tanks.size() - 1, -1, -1):
		var h := card()
		var w := words(h, BT.t("tank." + game.cfg.tanks[i].id))
		var b := side_button(h, BT.t("tank.here" if i == game.at else "tank.look"), col("accent"), _visit.bind(i))
		b.disabled = i == game.at
		live.append(func() -> void: w[1].text = BT.t("tank.info", {"n": BTNumber.short(game.tank_rate(i)), "w": roundi(float(game.tanks[i].water))}))

func _open() -> void:
	if game.open_tank():
		BT.audio.play("good", 0.8)
		BT.haptics.pulse(50)
		store()
		open_tab("animals")
		for a in game.cfg.animals:
			if int(a.tanks[0]) == game.at:
				popup(load("res://assets/animals/%s.webp" % a.id), BT.t("tank.new"), BT.t("tank." + game.cfg.tanks[game.at].id), BT.t("animal.%s.fact" % a.id))
				break

func _tab_ocean() -> void:
	list.add_child(title(BT.t("ocean.title") + "  " + BT.t("ocean.done", {"a": game.released, "b": game.cfg.rescues.size()}), 25, col("ink"), true))
	list.add_child(BTUI.label(BT.t("ocean.info"), 22, col("soft"), true))
	for i in mini(game.released + 1, game.cfg.rescues.size()):
		var r: Dictionary = game.cfg.rescues[i]
		var id: String = r.id
		var place := BT.t("tank." + game.cfg.tanks[int(r.tank)].id).to_lower()
		var h := card()
		var ic := BTUI.icon(load("res://assets/animals/%s.webp" % id), 92)
		h.add_child(ic)
		if i < game.released:
			words(h, BT.t("animal." + id), BT.t("ocean.home"))
		elif game.patient().is_empty():
			ic.modulate = Color(0.05, 0.15, 0.25, 0.35)
			words(h, "?", BT.t("ocean.wait", {"n": place}))
		else:
			var w := words(h, BT.t("animal." + id))
			var b := side_button(h, BT.t("ocean.release"), col("good"), _release)
			live.append(func() -> void:
				b.disabled = not game.is_strong()
				w[1].text = BT.t("ocean.ready") if game.is_strong() else BT.t("ocean.meals", {"a": game.meals, "b": int(r.meals), "n": place})
				if not game.is_strong() and float(game.tanks[int(r.tank)].water) < float(game.cfg.rescue_water):
					w[1].text += "\n" + BT.t("ocean.dirty"))

func _release() -> void:
	if not game.is_strong():
		return
	var id: String = game.patient().id
	if game.release():
		view.farewell(id)
		BT.audio.play("good", 0.9)
		BT.haptics.pulse(50)
		store()
		open_tab("ocean")
		popup(load("res://assets/animals/%s.webp" % id), BT.t("ocean.new"), BT.t("animal." + id), BT.t("animal.%s.fact" % id))
		if game.released == game.cfg.rescues.size():
			later(popup.bind(load("res://assets/animals/whaleshark.webp"), "", BT.t("win.title"), BT.t("win.info")))

func _tab_more() -> void:
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/things/ticket.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	match code:
		KEY_SPACE: view.feed(Vector2(randf_range(0.2, 0.8) * view.size.x, view.size.y * 0.3))
		KEY_C: view.wipe_next()
		KEY_LEFT: _visit(wrapi(game.at - 1, 0, game.tanks.size()))
		KEY_RIGHT: _visit(wrapi(game.at + 1, 0, game.tanks.size()))
