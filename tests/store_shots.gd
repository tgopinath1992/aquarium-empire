extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [4]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 6:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if "achievements" in main.game:
				main._tick(0.001)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: AquariumGame = main.game
	var n: int = [3, 1, 5, 4, 2, 1][i]
	var who := [{"goldfish": 3, "guppy": 2}, {"angelfish": 5, "guppy": 4}, {"clownfish": 5, "tang": 4, "seahorse": 2, "pufferfish": 1}, {"jellyfish": 5, "octopus": 1, "turtle": 2}, {"whaleshark": 1, "manta": 2, "turtle": 2}]
	var help := [{"plant": 2, "snail": 2}, {"plant": 2, "snail": 3}, {"seagrass": 2, "shrimp": 3, "coral_red": 2, "coral_fan": 1}, {"seagrass": 1, "shrimp": 3, "arch": 1, "coral_fan": 2}, {"seagrass": 2, "shrimp": 4, "starfish": 1, "arch": 1}]
	if i < 5:
		g.tanks.clear()
		for t in n:
			g.tanks.append({"animals": who[t].duplicate(), "helpers": help[t].duplicate(), "water": [96.0, 90.0, 97.0, 88.0, 90.0][i]})
		g.upgrades.levels = {"jar": 2, "filter": 2, "ticket": 2 + i, "pearl": 1}
		g.stats.values["fed"] = 90
		g.stats.values["wiped"] = 9
	else:
		g.tanks[0].animals = {"goldfish": 1}
	g.at = n - 1
	g.released = 3 if i == 3 else (5 if i == 2 else 0)
	g.meals = 9
	if i == 1:
		g.tanks[0].water = 45.0
		g.upgrades.levels = {}
	g.wallet.add("coins", [8400.0, 130.0, 3.6e7, 410000.0, 900.0, 0.0][i])
	g.food = 7.0
	main.open_tab(["animals", "water", "tanks", "ocean", "animals", "animals"][i])
	main.view.sync()
	for k in 260:
		for f in main.view._fish:
			main.view._swim(f, 0.05)
	if i < 2:
		main.view.feed(Vector2(main.view.size.x * 0.45, main.view.size.y * 0.35))
		main.view.feed(Vector2(main.view.size.x * 0.6, main.view.size.y * 0.4))
	if i == 4:
		main.popup(load("res://assets/animals/seahorse.webp"), BT.t("animal.fact"), BT.t("animal.seahorse"), BT.t("animal.seahorse.fact"))
