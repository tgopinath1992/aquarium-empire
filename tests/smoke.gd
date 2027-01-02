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
	# The autopilot, a surprise, goals, and the speed.
	main._queue.clear()
	main.close_popup()
	for i in 500:
		main._process(0.1)
		main.view._process(0.1)
		main.air._process(0.1)
		if i % 9 == 0 or main._overlay != null:
			main.view.queue_redraw()
			await get_tree().process_frame
			main.close_popup()
	ok = ok and main.game.stats.value("buys") > 0
	main.air._gift = {}
	# The view turns when it is dragged.
	var yaw: float = main.view.yaw
	main.view.press(Vector2(20, 300))
	main.view.move(Vector2(60, 300))
	main.view.move(Vector2(150, 305))
	main.view.release(Vector2(150, 305))
	ok = ok and absf(main.view.yaw - yaw) > 0.1 and main.view.has_turned
	main.air.bring_gift()
	ok = ok and main.air.touch(main.air.gift_place())
	main.goals.next()
	main._update_strip()
	main.set_speed(4)
	main.set_speed(1)
	main.auto = false
	BT.settings.set_value("reduced_motion", true)
	await get_tree().process_frame
	await get_tree().process_frame
	BT.settings.set_value("reduced_motion", false)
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
