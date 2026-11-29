extends "res://tests/shift_test.gd"

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._action("play")
	rig = game.rig
	game.desk._touch_mode = true
	game.account.cash = 210.00
	game._action("buy_yard_pump")
	check(not game.county.yard_dispenser,"an off-site order cannot build the bulk pump")
	game._action("interact")
	var door: Vector3 = game.county.Sites.OFFICE_DOOR
	await physics_frame
	stand(door+Vector3.FORWARD*2.,door)
	check(not game.at_office(),"fax orders require going inside")
	walk_to(door+Vector3.BACK)
	walk_to(game.FAX+Vector3.FORWARD)
	face(game.FAX)
	check(game.county.is_heated_shelter(rig.foot),"the walk from the apron reaches the sheltered fax desk")
	check(not rig.cast_ray(game.FAX+Vector3.UP*.6,game.FAX+Vector3.UP*5).is_empty(),"the dispatch machine has a solid roof")
	game._refresh()
	await tap_control("interact")
	await tap_control("parts_prev")
	await tap_control("buy_yard_pump")
	check(game.county.yard_dispenser and game.account.cash == 65.0,"the yard catalog installs the bulk pump at its quoted price")
	game.desk.dismiss()
	var hose: Vector3 = game.county.Fittings.NOZZLE
	stand(hose+Vector3.BACK*1.7,hose)
	rig.fuel = .25
	game._action("interact")
	check(game.desk.page == "bulk_pump" and not game.state.nozzle_ready,"the bulk hose cannot reach a wrecker clear across the yard")
	game.desk.dismiss()
	rig.set_spawn(hose+Vector3(4,0,5))
	stand(hose+Vector3.BACK*1.7,hose)
	game._refresh()
	await tap_control("interact")
	await process_frame
	await process_frame
	var box := Rect2()
	for hit in game.desk.surface.hit_boxes:
		if hit.id == "nozzle":
			box = hit.rect
	check(box.has_area(),"the handle becomes available at the truck")
	var event := InputEventScreenTouch.new()
	event.position = box.get_center()*game.desk.surface.unit
	event.pressed = true
	root.push_input(event,true)
	for tick in 60:
		game._physics_process(DT)
	event.pressed = false
	root.push_input(event,true)
	var level: float = rig.fuel
	check(is_equal_approx(game.nozzle.sale,3.60) and is_equal_approx(game.account.cash,61.4) and is_equal_approx(level,.325),"a one-second squeeze meters the same diesel and cash shown on the pump")
	game._physics_process(DT)
	check(rig.fuel == level,"letting go stops the sale immediately")
	resume_shift()
	await physics_frame
	await physics_frame
	check(game.county.yard_dispenser and is_equal_approx(rig.fuel,level) and is_equal_approx(game.account.cash,61.4),"partial fill, debit and pump installation survive restarting")
	game.county._build()
	check(game.county.yard_dispenser and game.county.fittings_model.is_inside_tree(),"a county rebuild keeps the installed pump")
	game.free()
	if not failures:
		print("CHECKS PASSED — yard pump installation, reach, nozzle hold/release and partial-fill balance")
	quit(int(failures > 0))
