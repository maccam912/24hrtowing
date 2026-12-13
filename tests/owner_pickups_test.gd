extends "res://tests/shift_test.gd"

func file_tow(ticket: Dictionary) -> void:
	game.job = ticket
	game.mode = "haul"
	game._dropped()
	game._file_slip(game._current_slip())
	game.job = {}
	game.mode = "available"

func visit(point: Vector3) -> void:
	rig.in_cab = true
	rig.set_spawn(point)
	game.sub_time = 0.
	game.clear_speech_queue()
	game._survey()

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.dispatch_seed = 84
	game._action("play")
	rig = game.rig
	file_tow(game.TutorialTow.ticket(1001))
	var paid: float = game.account.earned
	visit(game.SPAWN)
	check(game.stored.size()==1 and game.owners.history.is_empty(),"the customer waits while the operator is in the yard")
	visit(Vector3(0,0,135))
	check(game.stored.is_empty() and game.physical_cars.is_empty() and game.owners.history.size()==1,"the co-op owner picks up the starter repair while Brandt is out")
	check(game.completed==1 and game.account.earned==paid and game.slips[0].storage==12,"owner release leaves the original invoice and progression intact")
	var prints: Array = game.owners.tracks.snapshot()
	check(prints.size()>50 and prints.front()[0]==-5600 and prints.back()[0]>-400,"two continuous tire prints run out of the old stall and through the gate onto K")
	check(is_instance_valid(game.owners.stub) and game.owners.stub.visible,"a signed slip is clipped to the outside of the register")
	resume_shift()
	check(game.owners.tracks.snapshot()==prints and game.stored.is_empty(),"Continue keeps both the tire marks and the vacancy")
	visit(game.SPAWN)
	check(game.speaker=="DISPATCH" and "starter" in game.subtitle and game.owners.history.front().announced,"Arlene explains the starter on the first return")
	visit(game.SPAWN)
	check(game.sub_time<=0.,"the starter call doesn't repeat")
	rig.in_cab = false
	var book: Vector3 = game.County.Fittings.REGISTER
	stand(book+Vector3.BACK*1.4,book)
	game._action("interact")
	game._refresh()
	check(game.state.impound_total==0 and game.state.impound_rows[0].stall.begins_with("COLLECTED"),"history remains in the register without consuming a space")
	game._action("impound_0")
	check(game.yard_card.vin==game.TutorialTow.VIN and game.yard_card.from_stall=="FRONT  01" and not game.yard_card.owner.is_empty(),"the signed carbon records the original plate and bay")
	game.desk.dismiss()

	# Supply the same model and details from a routine pull, before filing.
	rig.in_cab = true
	game.job = game.Dispatch.ordinary(1,84,game.slips)
	game.job.merge({"reply":"baker_pull","driver_variant":1},true)
	game._clear_field_job()
	visit(game.SPAWN)
	check(is_instance_valid(game.owners.customer) and game.owners.rescued.variant==1,"the actual rescued driver has arrived for a refill")
	resume_shift()
	var person: Vector3 = game.owners.customer.global_position
	var counter: Vector3 = game.county.mai_counter_point()
	rig.in_cab = false
	stand(counter+Vector3.FORWARD*1.4,counter)
	game._action("interact")
	check(game.speaker=="MAI" and "coffee pot" in game.subtitle,"Mai can point out the familiar face without losing her interaction")
	stand(person+Vector3.FORWARD*1.3,person)
	check(game._site_action()=="old_customer","the returning driver is directly approachable")
	await physics_frame
	await physics_frame
	for i in 28:
		rig._walk(Vector2.UP,DT)
	check(rig.flat_distance(rig.foot,person)>.46,"the operator can't walk through the driver at the counter")
	game._action("interact")
	check(game.speaker=="DRIVER" and "batch" in game.subtitle and game.owners.rescued.road in game.subtitle,"the driver remembers the original tow and their shift")
	resume_shift()
	check(game._site_action()!="old_customer","the same rescue greeting cannot replay after Continue")
	visit(game.SPAWN)
	check(not is_instance_valid(game.owners.customer),"a thanked driver leaves when the shop is out of sight")
	game._file_slip(game.pending_slips.pop_front())

	var ordinary: Dictionary = game.Dispatch.legacy_ticket(1,game.audio.lines)
	ordinary.merge({"id":"rotation","number":1003},true)
	file_tow(ordinary)
	check(game.stored[0].yard_slot==0 and game.slips.back().storage==12,"the next intake can use the vacated space and earn its own fee")
	var odd: Dictionary = game.Dispatch.impossible(3,"ice_car",Vector3.ZERO,"bridge","Highway 64","Flowage","")
	file_tow(odd)
	var case_car: Dictionary = game.campaign.ticket(1005,"angie")
	file_tow(case_car)
	var tagged: Dictionary = ordinary.duplicate()
	tagged.merge({"number":1006,"vin":"1BTRS39C5WJ999999"},true)
	file_tow(tagged)
	game.stored.back().turned_north = true
	var positions := []
	for car in game.physical_cars: positions.append(car.global_position)
	# Allow an ordinary collection after a long gap. A car whose owner
	# is already approaching the gate follows the signed release out.
	for n in 16:
		game.slips.append({"number":1001+game.completed,"kind":"ditch"})
		game.completed += 1
	visit(Vector3(0,0,155))
	visit(Vector3(0,0,37))
	check(game.stored.size()==3 and game.owners._due(game)==-1,"the ordinary owner collects, preserving strange, case and turned cars")
	for i in game.physical_cars.size():
		check(game.physical_cars[i].global_position==positions[i+1],"remaining cars keep their own assigned spaces")
	check(rig.departures.size()==1 and rig.departures[0].car.get_meta("vin")==ordinary.vin,"an outbound driver uses the correct plate and car")
	if not rig.departures.is_empty():
		for i in 120:
			rig._trail(DT)
			game.owners.advance(DT,game)
		var started: Vector3 = rig.departures[0].car.position
		check(game.owners.tracks.multimesh.visible_instance_count < game.owners.tracks.history.size()*2,"prints stop behind the car")
		resume_shift()
		check(rig.departures.size()==1 and rig.departures[0].car.position.distance_to(started)<.01,"the departing owner does not respawn in the stall")
		for i in 840:
			rig._trail(DT)
			game.owners.advance(DT,game)
		check(rig.departures[0].car.position.x > -7.4,"the driver actually leaves through the yard gate")
		check(game.owners.tracks.multimesh.visible_instance_count == game.owners.tracks.history.size()*2,"fresh tracks reach the road after the car exits")
	game.free()
	if not failures:
		print("CHECKS PASSED — owner collection, stable stalls, signed history, fresh tracks, returning driver and witnessed departure")
	quit(int(failures > 0))
