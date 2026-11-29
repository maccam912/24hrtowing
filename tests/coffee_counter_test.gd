extends "res://tests/shift_test.gd"

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._action("play")
	game._action("rotation")
	rig = game.rig
	var ticket: int = game.job.number
	game.account.cash = .50
	game.desk._touch_mode = true
	rig.set_spawn(game.PUMP+Vector3(0,0,-8))
	game._action("interact")
	var counter: Vector3 = game.county.mai_counter_point()
	stand(counter+Vector3.FORWARD*1.4,counter)

	rig.warmth = .25
	rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	check(rig.warmth > .25,"the store warms an operator who only stops to talk")
	game._refresh()
	await tap_control("interact")
	check(game.speaker == "MAI" and not game.subtitle.is_empty() and game.desk.page.is_empty(),"the counter interaction talks to Mai directly")
	check(is_equal_approx(game.account.cash,.50) and rig.warmth < .30,"conversation leaves the till and ordinary shelter warming alone")
	game.sightings.seen["streetlights_out"] = true
	press_key(KEY_E)
	check(game.mai_lot_heard and game.speaker == "MAI" and game.subtitle == game.audio.lines.mai_lot[1],"Mai remembers the lot blackout when asked about it")

	game.save()
	var legacy: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
	legacy.rig["coffee_left"] = 120.0
	legacy.account.equipment["coffee_maker"] = true
	game._restore(legacy)
	check(game.job.number == ticket and game.mai_lot_heard,"the old shift restores its active slip and Mai’s conversation")
	check(is_equal_approx(game.account.cash,39.50) and not game.account.owns("coffee_maker"),"the retired brewer is removed and its purchase price credited")

	var outside: Vector3 = game.PUMP+Vector3.RIGHT*6
	stand(outside,outside+Vector3.RIGHT)
	rig.warmth = .25
	rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	check(rig.warmth < .25,"the old timer does not prevent cooling outdoors")
	var original_phase: String = rig.phase
	rig.phase = "cable"
	var start: Vector3 = rig.foot
	rig._walk(Vector2(0,-1),.25)
	var step: Vector3 = rig.foot-start
	check(is_equal_approx(Vector2(step.x,step.z).length(),.75),"the old timer does not change the cable-carrying pace")
	rig.phase = original_phase

	resume_shift()
	check(is_equal_approx(game.account.cash,39.50) and not game.saved_data.account.equipment.has("coffee_maker"),"restarting the saved shift keeps the single brewer credit")
	check(not game.saved_data.rig.has("coffee_left"),"the old coffee timer is omitted on the next save")
	stand(counter+Vector3.FORWARD*1.4,counter)
	press_key(KEY_E)
	check(game.speaker == "MAI" and game.subtitle != game.audio.lines.mai_lot[1],"resuming does not replay the one-time blackout conversation")
	game.free()
	if not failures:
		print("CHECKS PASSED — direct counter conversation, shelter and retired coffee save compatibility")
	quit(int(failures > 0))
