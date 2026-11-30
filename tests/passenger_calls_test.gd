extends "res://tests/campaign_test.gd"

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game._action("play")
	game.desk._touch_mode = true
	rig = game.rig
	var history := []
	var riders := {}
	var summer_calls := 0
	for n in 180:
		var call: Dictionary = game.Dispatch.ordinary(n,23,history,true)
		history.append(game.Dispatch.issue_slip(call,100,101,103,0,"03:30"))
		if call.kind != "passenger":
			continue
		var rider: Dictionary = game.Rides.rider(call)
		check(rider.person.to_lower() in call.dispatch.to_lower() or rider.id == "summer_driver","radio names the requested passenger")
		check(game.Rides.destination(call) in call.dispatch and history.back().rider == rider.id,"ticket, destination and filed ride match")
		if rider.id == "summer_driver":
			summer_calls += 1
		riders[rider.id] = call
	check(riders.size() == 6 and summer_calls == 1,"five rotating rural riders without a second summer-driver encounter")
	for who: String in riders:
		await ride_to_counter(riders[who])
	# Old summer rides used the job kind and model, without a destination key.
	var legacy: Dictionary = riders.switchboard.duplicate(true)
	legacy.erase("rider")
	legacy.id = "summer_driver"
	legacy.driver_variant = 2
	check(game.Rides.destination(legacy) == "Esker Fuel & Food","legacy summer ride keeps the original destination")
	game.free()
	if not failures:
		print("CHECKS PASSED — recurring passenger calls, walking both doors, physical drops, continued rotation and saved pedestrians")
	quit(int(failures > 0))

func ride_to_counter(call: Dictionary) -> void:
	rig.set_spawn(game.SPAWN,-PI/2)
	rig.in_cab = true
	game.tow_guidance = true
	game.accept(call)
	var driver: Vector3 = rig.get_witness_position()
	game._refresh()
	var parking: Dictionary = game.drive_marks.parking
	check(game.drive_marks.visible and not parking.is_empty(),"pickup arrows reach the waiting "+call.person)
	if parking.is_empty(): return
	rig.set_spawn(parking.point,atan2(-parking.forward.x,-parking.forward.z))
	check(driver.distance_to(rig.truck.position) <= game.Rides.BOARDING_RANGE and rig.truck.to_local(driver).x > 0.,
		"marked pickup puts the rider within reach on the passenger side")
	rig.in_cab = false
	game._refresh()
	check(game.work_mark.visible and game.work_mark.target_for(game).is_equal_approx(driver+Vector3.UP),
		"on-foot marker identifies the rider")
	inspect_at("offer_ride",driver)
	check(rig.phase == "boarding" and rig.witness.visible,"driver starts outside the cab")
	for tick in 55:
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	var walking: Vector3 = rig.witness.position
	check(walking.distance_to(driver) > .5,"the person actually walks to the passenger side")
	resume_shift()
	check(rig.phase == "boarding" and rig.witness.position.is_equal_approx(walking),"restart resumes the walk from the same prints")
	for tick in 1000:
		if rig.phase == "passenger": break
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	check(rig.phase == "passenger" and not rig.witness.visible and rig.survey_passenger.visible,"one person reaches a visible cab seat")
	var inside_model: int = rig.survey_passenger.get_meta("model")
	resume_shift()
	check(rig.phase == "passenger" and rig.survey_passenger.get_meta("model")==inside_model and rig.survey_passenger.get_node("AnimationPlayer").current_animation=="seated","restart keeps the rider and seated animation")
	rig.in_cab = true
	game.tow_guidance = true
	game._refresh()
	parking = game.drive_marks.parking
	check(game.drive_marks.visible and not parking.is_empty(),"continued passenger call has arrows to "+game.Rides.destination(call))
	if parking.is_empty(): return
	rig.set_spawn(parking.point,atan2(-parking.forward.x,-parking.forward.z))
	check(game._site_action() == "let_out", "marked curb accepts the passenger drop")
	rig.in_cab = false
	var latch: Vector3 = rig.body.to_global(rig.Truck.DOOR_HANDLE)
	stand(latch+rig.truck.global_basis.x*.8,latch)
	game._refresh()
	check(game.work_mark.visible and game.work_mark.target_for(game).is_equal_approx(latch) and game._site_action() == "let_out",
		"the marked passenger door lets the rider out from the curb")
	rig.in_cab = true
	var curb: Vector3 = game.Rides.target(call)
	rig.set_spawn(Vector3(curb.x,0,0),-PI/2)
	game.sub_time = 0.0
	game._survey()
	check(game._site_action() != "let_out" and game.mode == "fieldwork","stopping on the highway does not drop anyone at a building")
	check(game.speaker == "DRIVER" and game.subtitle == game.Rides.local_approach(call,rig.truck.position),"rider identifies their entrance before the turn")
	var frontage: String = {"memorial":"NIGHT ENTRANCE","highway_shop":"CREW DOOR","esker":"pumps"}[game.Rides.rider(call).drop]
	game._action("talk_in")
	check(game.speaker == "DISPATCH" and frontage in game.subtitle and "right" in game.subtitle,
		"dispatch gives the eastbound arrival side and the passenger's entrance")
	rig.set_spawn(Vector3(curb.x,0,0),PI/2)
	game._action("talk_in")
	check(frontage in game.subtitle and "left" in game.subtitle and call.vehicle not in game.subtitle,
		"facing west reverses the arrival side while keeping the same frontage")
	# Park at the edge of each frontage, outside the original narrow drop box.
	var edge := Vector3(curb.x-17,0,9)
	if game.Rides.rider(call).drop == "highway_shop": edge = Vector3(curb.x+22,0,17)
	rig.set_spawn(edge)
	rig.speed = .7
	check(game._site_action() != "let_out","a moving wrecker keeps the door closed")
	game._refresh()
	check("Stop anywhere here" in game.state.feedback,"the driver sees where they can brake for the drop")
	rig.speed = 0
	game._survey()
	check(game._site_action()=="let_out" and game.mode == "fieldwork","the passenger waits for the operator to use the latch")
	rig.set_spawn(parking.point,atan2(-parking.forward.x,-parking.forward.z))
	game._refresh()
	await tap_control("interact")
	check(game.mode == "available" and not rig.exiting_riders.is_empty() and not rig.survey_passenger.visible,"front seat is empty and the rider is walking when rotation reopens")
	check(game.drive_marks.visible and game.drive_marks.parking.point.distance_to(game.County.Sites.OFFICE_DOOR)<10.,
		"the completed ride guides its unfiled slip to the office")
	var slip: Dictionary = game.pending_slips.back()
	check(slip.number == call.number and slip.pay == 38 and slip.destination == game.Rides.destination(call),"one county transport slip pays the call-out without a hookup")
	game._action("rotation")
	check(game.mode == "fieldwork","take another call before the passenger reaches the door")
	for tick in 40:
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	var sidewalk: Vector3 = rig.exiting_riders[0].person.position
	resume_shift()
	check(rig.exiting_riders.size() == 1 and rig.exiting_riders[0].person.position.is_equal_approx(sidewalk),"pedestrian and next ticket both survive a cold save")
	var last: Vector3 = sidewalk
	for tick in 1600:
		if rig.exiting_riders.is_empty(): break
		last = rig.exiting_riders[0].person.position
		rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
	check(rig.exiting_riders.is_empty() and last.distance_to(game.Rides.inside_door(call)) < .30,"rider crosses the actual doorway before leaving the scene")
