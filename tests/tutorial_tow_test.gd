extends "res://tests/shift_test.gd"

func expect_step(words: String) -> void:
	game._refresh()
	check(words in game.state.feedback and game.state.hint_action == game.state.feedback,
		"expected tutorial step with '%s', got '%s'" % [words,game.state.feedback])

func expect_mark(point: Vector3, fitting: String) -> void:
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(point) < .26,
		"the on-foot guide should mark " + fitting)

# Use the same path and progress as the windshield markings. A little steering
# lookahead lets the physical truck negotiate the curves instead of pivoting.
func drive_marked_route() -> void:
	var guide = game.drive_marks
	for tick in 6000:
		if tick % 8 == 0:
			game._refresh()
		if guide.path.size() < 2:
			check(false, "the tutorial supplies a driving path")
			return
		var at := Vector2(rig.truck.position.x, rig.truck.position.z)
		if at.distance_to(guide.path[-1]) < 2.5:
			return
		var aim := minf(guide.progress + 8.5, guide.distances[-1])
		var next := clampi(guide.distances.bsearch(aim), 1, guide.path.size() - 1)
		var direction: Vector2 = guide.path[next - 1].direction_to(guide.path[next])
		var offset: Vector2 = guide.path[next - 1] + direction * (aim - guide.distances[next - 1]) - at
		var desired := atan2(-offset.x, -offset.y)
		var error := angle_difference(rig.heading, desired)
		var target := 4.2 if absf(error) > .15 or at.distance_to(guide.path[-1]) < 13. else 7.0
		rig.set_controls(Vector2(clampf(-error * 2.4, -1., 1.), -1. if rig.speed < target else 0.),
			Vector2.ZERO, false, rig.speed > target + .4, DT)
	check(false, "the steered wrecker can follow the ground marks to its parking place")

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game.dispatch_seed = 84
	game._action("play")
	rig = game.rig
	var opening: Dictionary = game.saved_data.duplicate(true)
	var waiting: Dictionary = game.rotation_offer.duplicate()
	press_key(KEY_R)
	await process_frame
	await process_frame
	var choices: Array = game.desk.surface.key_choices()
	check(choices.front() == "tutorial_tow" and "respond" in choices, "the first radio offers a guided or ordinary call")
	press_key(KEY_ENTER)
	check(game.TutorialTow.matches(game.job) and game.job.number == 1001 and game.mode == "fieldwork",
		"the first keyboard choice starts the guided tow")
	check(not rig.snatch_block and not rig.second_winch and rig.witness == null, "only the stock wrecker and sedan are needed")
	check(game.rotation_offer == waiting, "taking the tutorial holds the county call")
	game._survey()
	expect_step("W to drive")
	check(not game.work_mark.visible,"the on-foot mark stays out of the driving view")
	game._action("tutorial_tow")
	check(game.job.number == 1001 and not game.state.tutorial_available,"an open ticket cannot be interrupted by another tutorial")

	# Drive past the co-op, turn in the open apron and pull into its painted pocket.
	drive_marked_route()
	stop()
	expect_step("Press E to step out")
	press_key(KEY_E)
	var car_at: Vector3 = rig.car.position
	stand(car_at + Vector3.BACK * 2,car_at)
	expect_step("Press E beside the sedan")
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(car_at) < 3.0,
		"the first mark gives the operator a spot to flare the sedan")
	press_key(KEY_E)
	expect_step("left rear wheels")
	var panel: Vector3 = rig.panel_point()
	var outside: Vector3 = -rig.truck.global_basis.x
	expect_mark(rig.body.get_node("Hydraulics").global_position,"the winch panel after the flare")
	stand(panel+outside,panel)
	expect_step("chock")
	press_key(KEY_E)
	expect_step("bumper nearest")
	var far_eye: Vector3 = rig.eyelet_point(1)
	stand(far_eye+rig.car.global_basis.z,far_eye)
	expect_step("Walk around to the tow eye")
	check(rig.action_id()=="other_bumper","the guided tow leads back around the sedan at the wrong bumper")
	var eye: Vector3 = rig.eyelet_point(-1)
	expect_mark(eye,"the correct tow eye even from the other bumper")
	stand(eye-rig.car.global_basis.z,eye)
	expect_step("hook the tow eye")
	press_key(KEY_E)
	expect_step("left rear panel")
	resume_shift()
	expect_step("left rear panel")
	expect_mark(rig.body.get_node("Hydraulics").global_position,"the live panel after resuming an attached line")
	check(rig.phase == "rigged" and rig.flame != null, "continuing keeps the attached line and flare")
	game.action_prompts = "off"
	game._refresh()
	check(game.state.feedback.is_empty() and "left rear panel" in game.state.hint_action, "the lesson is still in the truck log with HUD prompts off")
	game.action_prompts = "auto"
	game.desk._touch_mode = true
	stand(panel+outside*2.64,panel)
	expect_step("Hold WINCH")
	await process_frame
	await process_frame
	var touch := InputEventScreenTouch.new()
	for entry in game.desk.surface.hit_boxes:
		if entry.id == "work":
			touch.position = entry.rect.get_center() * game.desk.surface.unit
	touch.pressed = true
	root.push_input(touch,true)
	game._physics_process(DT)
	check(rig.working,"a touch at the outer edge of the panel starts the drum")
	stand(rig.foot,rig.foot+outside)
	game._physics_process(DT)
	expect_step("Hold WINCH")
	check(rig.working and game.state.work_available,"turning to watch the load keeps the held control and dial visible")
	stand(panel+outside*3.1,panel)
	game._physics_process(DT)
	game._refresh()
	check(not rig.working and not game.state.work_available,"walking out of reach stops the drum and clears WINCH")
	touch.pressed = false
	root.push_input(touch,true)
	stand(panel+outside,panel)
	rig.slip_cooldown = .5
	expect_step("Release the winch")
	check(game.state.drum_slipped and game.state.prompt == game.state.hint_action,"the panel, dial and lesson agree while the drum settles")
	for tick in 32: rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	expect_step("Hold WINCH")
	check(not game.state.drum_slipped,"the dial clears after the drum settles")
	for tick in 1800:
		if rig.phase != "rigged": break
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,true,false,DT)
	check(rig.phase == "at_lift","the straight pull reaches the lift with the stock cable")
	expect_step("Tap USE at the panel to raise")
	await tap_control("interact")
	check(rig.loaded and game.mode == "haul" and game.county.drop_guide.visible, "lifting assigns the lit storage pad")
	expect_step("ENTER CAB")
	expect_mark(rig.body.to_global(rig.Truck.DOOR_HANDLE*Vector3(-1.,1.,1.)),"the cab door when it is time to haul")
	stand_at_cab_door(-1)
	await tap_control("interact")
	resume_shift()
	check(rig.loaded and game.mode == "haul" and rig.in_cab, "continuing the haul keeps the strapped sedan")
	drive_marked_route()
	stop()
	check(rig.at_dropoff() and rig.odo-game.pickup_odo > .2, "the hooked sedan can be driven into storage")
	expect_step("EXIT CAB")
	await tap_control("interact")
	panel = rig.panel_point()
	stand(panel-rig.truck.global_basis.x,panel)
	expect_step("release the sedan")
	expect_mark(rig.body.get_node("Hydraulics").global_position,"the panel that releases the stored car")
	await tap_control("interact")
	check(game.mode == "invoice" and not rig.loaded and game.stored.size() == 1, "unloading stores the same sedan")
	expect_step("Walk south to the lit OFFICE / FAX door beside EVIDENCE HOLD")
	resume_shift()
	await physics_frame
	expect_step("Walk south to the lit OFFICE / FAX door beside EVIDENCE HOLD")
	var door: Vector3 = game.County.Sites.OFFICE_DOOR
	expect_mark(door+Vector3.UP*1.25,"the open office door from the storage bay")
	walk_to(door+Vector3.FORWARD*3.0)
	expect_step("Go through the open OFFICE / FAX door")
	walk_to(door+Vector3.BACK*1.5)
	expect_step("face the cream fax machine")
	expect_mark(game.FAX+Vector3.UP*.2,"the fax machine from inside the office")
	walk_to(game.FAX+Vector3.FORWARD*1.5)
	expect_step("send the fax and finish the tutorial")
	await tap_control("interact")
	check(game.mode == "available" and game.desk.page.is_empty() and game.completed == 1 and
		game.account.earned == game.slips[0].pay and game.slips[0].loaded > 0, "filing pays a normal loaded tow exactly once")
	check(not game.work_mark.visible,"filing the tutorial clears its last world mark")
	check("TUTORIAL COMPLETE" in game.state.speaker and "on your own now" in game.state.subtitle and
		"from the cab" in game.state.subtitle, "Arlene ends the lesson on the gameplay HUD and points to the next call")
	game._action("fax")
	resume_shift()
	stand_at_cab_door(-1)
	await tap_control("interact")
	await tap_control("radio")
	await process_frame
	await process_frame
	check("tutorial_tow" not in game.desk.surface.key_choices() and game.completed == 1, "the filed tutorial stays off the radio after continue")
	await tap_control("respond")
	check(game.job.get("vin") == waiting.vin and game.job.number == 1002, "the waiting rotation takes the next slip")
	await check_returning_operator(opening)
	game.free()
	if failures == 0: print("CHECKS PASSED — guided co-op tow from radio through storage, fax and ordinary dispatch")
	quit(int(failures > 0))

func walk_to(point: Vector3) -> void:
	for tick in 900:
		var offset: Vector3 = point - rig.foot
		if Vector2(offset.x,offset.z).length() < .2:
			return
		rig.camera_yaw = atan2(-offset.x,-offset.z)
		rig.set_controls(Vector2.UP,Vector2.ZERO,false,false,DT)
	check(false,"unable to walk to %s from %s" % [point,rig.foot])

func check_returning_operator(opening: Dictionary) -> void:
	game._restore(opening)
	for i in 3:
		var job: Dictionary = game.Dispatch.ordinary(i,game.dispatch_seed,game.slips)
		game._file_slip(game.Dispatch.issue_slip(job,19240,19241,19242,30,"03:20"))
	var ditch: Dictionary = game.Dispatch.legacy_ticket(0,game.audio.lines)
	ditch.number = 1004
	game.pending_slips.append(game.Dispatch.issue_slip(ditch,19242,19243,19243,30,"03:40"))
	resume_shift()
	await tap_control("radio")
	await tap_control("tutorial_tow")
	check(game.TutorialTow.matches(game.job) and game.job.number == 1005 and game.pending_slips.size() == 1,
		"a returning operator can take the tutorial by touch with a field slip waiting")
	expect_step("Hold GAS")
