extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: BTShell = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var ok := true
	main.game.wallet.add("coins", 1e12)
	for i in 4:
		for id in ["goldfish", "angelfish", "tang", "octopus"]:
			main.game.add_animal(id)
		for id in ["snail", "shrimp", "arch", "plant"]:
			main.game.add_helper(id)
		main._open()
		main.close_popup()
	for i in 6:
		main.game.at = int(main.game.patient().tank)
		main.view.sync()
		for n in 60:
			main.game.feed_patient()
			main.game.tanks[main.game.at].water = 100.0
		main._release()
		main.close_popup()
	ok = ok and main.game.released == 6
	main.game.tanks[main.game.at].water = 20.0
	main._key(KEY_C)
	for n in 60:
		main._key(KEY_SPACE)
		main.game.food = 5.0
		main.view._process(0.1)
		main._process(0.1)
	ok = ok and main.game.stats.value("wiped") == 1.0
	ok = ok and main.game.stats.value("fed") > 10.0
	main._key(KEY_LEFT)
	for t in main.tabs:
		main.open_tab(t)
		main._update()
		await get_tree().process_frame
		ok = ok and main.list.get_child_count() > 0
	main._came_back(4000.0)
	main.ask_reset()
	await get_tree().process_frame
	main.close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	await get_tree().process_frame
	await get_tree().process_frame
	main.open_tab("more")
	ok = ok and main.list.get_child_count() > 4
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)
