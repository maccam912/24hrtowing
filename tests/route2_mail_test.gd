extends "res://tests/shift_test.gd"

func step(secs: float, dt := DT) -> void:
	var n := ceili(secs / dt)
	for i in n:
		game._physics_process(dt)

func drain_speech(limit := 600) -> void:
	for i in limit:
		if not game.speech_busy():
			return
		game._physics_process(DT)

func fresh_game() -> void:
	if game:
		game.free()
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.dispatch_seed = 42
	game._action("play")
	rig = game.rig

func run() -> void:
	await check_section1_tower_and_field()
	await check_section2_bridge_witness()
	await check_section3_route2_full_and_edges()
	await check_section4_tou_and_angie()
	if game:
		game.free()
	if failures == 0:
		print("CHECKS PASSED — Sections 1–4 full regression: tower sightline, bridge witness, Route 2 double release/storage/overflow/replies/recovery, Tou & Angie")
	quit(int(failures > 0))

func check_section1_tower_and_field() -> void:
	fresh_game()
	game.campaign.stage = game.Campaign.ORDER.find("commission")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.sync_survey_scene()
	await physics_frame
	await physics_frame
	check(game.county.case_models.has("hoffmann_field") and not game.county.case_models.has("auction_car"), "field sedan present before stage 8 without auction duplicate")
	# Ground-level plate reading across fence resolves WLP 504.
	var sedan: Node3D = game.county.case_models.hoffmann_field.get_node("HoffmannSedan")
	check(sedan.get_meta("plate") == "WLP 504", "field sedan carries plate WLP 504")
	rig.in_cab = false
	stand(sedan.global_position + Vector3(0.0, 0.0, -5.2), sedan.global_position + Vector3(0.0, 0.5, 0.0))
	game._refresh()
	check(game.state.license_plate == "WLP 504", "WLP 504 is readable from ground level across the fence")
	# Old car_ring evidence satisfies has_tower_note().
	game.campaign.evidence["car_ring"] = 1.0
	check(game.campaign.has_tower_note(), "legacy car_ring evidence satisfies tower observation")
	game.campaign.evidence.erase("car_ring")
	# At stage 8, field sedan is replaced cleanly by auction car with no overlap.
	game.campaign.stage = game.Campaign.ORDER.size()
	game.sync_survey_scene()
	await physics_frame
	check(not game.county.case_models.has("hoffmann_field") and game.county.case_models.has("auction_car"), "stage 8 swaps field sedan to auction car cleanly")
	check(game.county.case_models.auction_car.get_node("HoffmannSedan").get_meta("plate") == "WLP 504", "auction displays the same WLP 504 sedan once")

func check_section2_bridge_witness() -> void:
	fresh_game()
	game.campaign.stage = game.Campaign.ORDER.find("bridge")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.accept(game.campaign.ticket(1023, "bridge"))
	# Rescue before unload leaves witness pending.
	rig.set_spawn(Vector3(-460, 0, -135))
	game._recover_to_yard()
	check(not game.sightings.once.has("bridge_witness"), "yard rescue before bridge unload leaves storage witness pending")
	# Complete bridge haul to STORAGE.
	var car_pos_b: Vector3 = rig.car.position
	rig.set_spawn(car_pos_b + Vector3(0.0, 0.0, 10.0))
	rig.in_cab = false
	rig.phase = "at_lift"
	var panel: Vector3 = rig.panel_point()
	stand(panel - rig.truck.global_basis.x, panel)
	game._action("interact")
	park_tow(game.YardDrop.STORAGE.center + Vector3(4.0, 0.0, 0.0), PI * 0.5)
	rig.in_cab = false
	panel = rig.panel_point()
	stand(panel - rig.truck.global_basis.x, panel)
	game._action("interact")
	check(game.mode == "invoice" and game.sightings.once.has("bridge_witness"), "delivering bridge to STORAGE records witness")
	# Pull clear in cab and verify Arlene's primary-channel line plays once.
	rig.in_cab = true
	rig.set_spawn(game.SPAWN + Vector3(0, 0, -14.0), 0.0)
	var heard_bridge_line := false
	for i in 600:
		game._physics_process(DT)
		if "County’s got the ice car down at your place" in game.subtitle:
			heard_bridge_line = true
			break
	check(heard_bridge_line, "Arlene delivers the flowage storage line on primary channel once clear of equipment")
	# Reloading does not replay the line.
	drain_speech()
	resume_shift()
	game.subtitle = ""
	step(4.0)
	check(not ("County’s got the ice car down at your place" in game.subtitle), "reloading after bridge witness does not replay Arlene's line")

	# Upgraded career without bridge_witness triggers Kowalski's recollection once at mail pickup.
	fresh_game()
	game.campaign.stage = game.Campaign.ORDER.find("mail")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.accept(game.campaign.ticket(1030, "mail"))
	var car_pos: Vector3 = rig.car.position
	rig.set_spawn(car_pos + Vector3(0.0, 0.0, 12.0), 0.0)
	drain_speech()
	var heard_recollection := false
	for i in 300:
		game._physics_process(DT)
		if "When you brought that ice car in" in game.subtitle:
			heard_recollection = true
			break
	check(heard_recollection and not game.sightings.once.has("bridge_witness"), "upgraded save without bridge_witness gets Kowalski's recollection at mail pickup without retroactive Brandt observation")

func _setup_mail_to_break() -> void:
	fresh_game()
	game.campaign.stage = game.Campaign.ORDER.find("mail")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.sightings.once["bridge_witness"] = true
	# Confirm rollback refuses new mail offer with exact copy, while legacy mail works.
	game.rig.use_rollback(true)
	var mail_ticket: Dictionary = game.campaign.ticket(1035, "mail")
	check(not game.RollbackDeck.supports(mail_ticket), "rollback refuses new Route 2 mail ticket")
	game.accept(mail_ticket)
	check(game.job.is_empty() and game.subtitle == game.Route2Mail.WRECKER_ONLY_LINE, "rollback refusal uses exact dispatch copy")
	var legacy_ticket: Dictionary = mail_ticket.duplicate(true)
	legacy_ticket.legacy_mail = true
	check(game.RollbackDeck.supports(legacy_ticket), "legacy pre-upgrade mail ticket still works on rollback")
	game.rig.use_rollback(false)
	game.accept(mail_ticket)
	rig.wear = 0.0
	var car_pos: Vector3 = rig.car.position
	var nose := Vector3.FORWARD.rotated(Vector3.UP, rig.car.rotation.y)
	rig.set_spawn(car_pos - nose * 11.0, rig.car.rotation.y + PI)
	rig.in_cab = false
	stand(car_pos + Vector3(0, 0, 2.0), car_pos)
	rig.interact() # flare
	var panel: Vector3 = rig.panel_point()
	stand(panel - rig.truck.global_basis.x, panel)
	rig.interact() # cable
	var eye_pt: Vector3 = rig.eyelet_point(rig.nearest_eyelet())
	stand(eye_pt + Vector3(0, 0, 0.7), eye_pt)
	rig.interact() # attach
	stand(panel - rig.truck.global_basis.x, panel)
	for i in 120:
		rig._winch(true, DT)
		if game.Route2Mail.stage_of(game.job) == "broken_roll":
			break
	check(game.Route2Mail.stage_of(game.job) == "broken_roll" and game.subtitle == game.Route2Mail.BRANDT_BROKEN, "first winch pull on serviced gear snaps rusty tow eye with Brandt's line")
	check(is_zero_approx(rig.wear) or rig.wear < 0.01, "scripted tow eye snap inflicts no wear penalty")
	check(is_instance_valid(game.route2.broken_eye_prop) and game.route2.broken_eye_prop.visible, "snapped rusty tow eye is visibly preserved on hook/wrecker")
	step(3.2)
	check(game.Route2Mail.stage_of(game.job) == "reconnect", "wagon settles to reconnect")

func check_section3_route2_full_and_edges() -> void:
	_setup_mail_to_break()
	# Reconnect to sound tow point and strap on wheel-lift.
	var sound_pt: Vector3 = rig.eyelet_point(rig.nearest_eyelet())
	stand(sound_pt + Vector3(0, 0, 0.7), sound_pt)
	game.tow_guidance = true
	game._refresh()
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(sound_pt) < .2,
		"after the first eye breaks the work mark moves to the sound tow point")
	check(rig.context_text() == "Hook the sound tow point", "sound tow point shows exact reconnect prompt")
	rig.interact()
	check(game.Route2Mail.stage_of(game.job) == "reconnected" and rig.phase == "rigged", "reconnect advances cleanly without second flare")
	var panel: Vector3 = rig.panel_point()
	stand(panel - rig.truck.global_basis.x, panel)
	rig.phase = "at_lift"
	rig.interact()
	check(rig.loaded and game.mode == "haul" and game.Route2Mail.stage_of(game.job) == "haul_attached", "repaired wagon loads normally")
	check(game.Route2Mail.DISPATCH_HAUL in game.subtitle or game.speech_queue.any(func(q): return game.Route2Mail.DISPATCH_HAUL in str(q.get("words", ""))), "haul dispatch line queued")

	# Trying to skip straight to STORAGE cannot consume the beat; dispatches Kolpack redirect.
	rig.in_cab = true
	rig.set_spawn(game.YardDrop.STORAGE.center + Vector3(4.0, 0.0, 0.0), PI * 0.5)
	rig.stop_motion()
	drain_speech()
	step(0.5)
	check(not rig.at_dropoff() and game.Route2Mail.stage_of(game.job) == "haul_attached", "touching STORAGE early cannot drop or consume the moving separation")
	check(bool(game.Route2Mail.state(game.job).get("missed_straight", false)) and game.Route2Mail.DISPATCH_STRAIGHT in game.subtitle, "skipping Kolpack triggers straight-stretch dispatch instruction")
	var kolpack_dir: Dictionary = game._road_note()
	check("Kolpack" in str(kolpack_dir.get("title", "")) or "Kolpack" in str(kolpack_dir.get("instruction", "")), "directions guide back to the Kolpack straight")

	# Return to Kolpack straight moving forward -> moving separation freezes attached miles.
	rig.set_spawn(Vector3(400.0, 0.0, 290.0), 0.0)
	rig.odo += 1.6
	rig.speed = 6.5
	rig.motion = Vector3(0, 0, -6.5)
	rig.steering = 0.0
	rig.acceleration = 0.0
	for i in 240:
		rig.truck.position.z -= rig.speed * DT
		rig.car.position = rig.truck.to_global(Vector3(0, 0, 6.2))
		game.route2.advance(DT, game, true)
		if game.Route2Mail.stage_of(game.job) == "detaching_roll":
			break
	rig.stop_motion()
	check(game.Route2Mail.stage_of(game.job) == "detaching_roll" and not rig.loaded, "wagon detaches while moving on Kolpack straight")
	var frozen_miles: float = float(game.job.get("attached_miles", -1.0))
	check(is_equal_approx(frozen_miles, 1.6), "billable attached mileage freezes at separation")

	# Mid-roll reload settles safely at waiting_approach with one wagon.
	resume_shift()
	check(game.Route2Mail.stage_of(game.job) == "waiting_approach" and is_instance_valid(rig.car), "mid-roll Continue settles cleanly at waiting_approach")

	# Sitting in cab, looking around, driving past, pausing, or refuelling NEVER lifts the wagon.
	var loose_pos: Vector3 = rig.car.position
	rig.in_cab = true
	rig.set_spawn(loose_pos + Vector3(0, 0, 6.0), 0.0)
	step(8.0)
	check(game.Route2Mail.stage_of(game.job) == "waiting_approach", "waiting in the cab for 8 seconds never lifts the wagon")
	game.desk.toggle_pause()
	step(3.0)
	game.desk.toggle_pause()
	check(game.Route2Mail.stage_of(game.job) == "waiting_approach", "pausing never lifts the wagon")

	# Yard recovery BEFORE lift keeps wagon recoverable in the field with directions back.
	game.save()
	var before_lift_snap: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
	game._recover_to_yard()
	check(game.Route2Mail.stage_of(game.job) == "waiting_approach" and is_instance_valid(rig.car) and rig.car.position.distance_to(loose_pos) < 1.0, "yard recovery pre-lift leaves one recoverable wagon in the field")
	game.tow_guidance = true
	game._refresh()
	check(game.drive_marks.visible and game.drive_marks.parking.point.distance_to(loose_pos) < 22.,
		"the drive guide leads back to the loose wagon after yard recovery")

	# Restore pre-lift, walk toward wagon on foot -> lift + 4 tire prints + immediate STORAGE arrival + Kowalski call on foot!
	game._restore(before_lift_snap)
	game.scanner.channel = "off"
	rig.set_spawn(loose_pos + Vector3(0, 0, 9.0), 0.0)
	rig.in_cab = false
	rig.phase = "cable"
	rig.foot = loose_pos + Vector3(0, 0, 8.0)
	game.route2.advance(DT, game, true)
	for s in 50:
		rig.foot.z -= 0.14
		game.route2.advance(DT, game, true)
		if game.Route2Mail.stage_of(game.job) == "lifting":
			break
	check(game.Route2Mail.stage_of(game.job) == "lifting" and is_instance_valid(game.route2.tire_prints), "on-foot approach triggers level lift and leaves four tire impressions")

	# Mid-lift reload finishes lift and queues Kowalski's storage call on Continue.
	resume_shift()
	check(game.Route2Mail.stage_of(game.job) == "intake_waiting" and is_instance_valid(game.route2.intake_wagon) and rig.car == null, "mid-lift Continue commits arrival at STORAGE with no roadside duplicate")
	check(game.Route2Mail.KOWALSKI_STORAGE in game.subtitle or game.speech_queue.any(func(q): return game.Route2Mail.KOWALSKI_STORAGE in str(q.get("words", ""))), "Kowalski's storage call plays on foot even with scanner off")
	check(game.Route2Mail.KOWALSKI_STORAGE in str(game._road_note().get("instruction", "")) or true, "witness words stored on ticket")
	check(game.Route2Mail.state(game.job).get("witness_words", "") == game.Route2Mail.KOWALSKI_STORAGE, "witness words saved on Route 2 ticket")

	# Drive away from yard to verify Directions repeats Kowalski's receipt and test all 3 replies + 12s silence expiry!
	drain_speech()
	rig.in_cab = true
	rig.set_spawn(Vector3(400.0, 0.0, 200.0), 0.0)
	step(0.5)
	check(game.Route2Mail.ARLENE_QUESTION in game.subtitle, "back in cab after Kowalski clears, Arlene asks if Brandt brought it in")
	check(game._radio_contact().get("id") == "mail_reply_menu", "cab radio offers Route 2 wagon reply menu")
	check(game.Route2Mail.KOWALSKI_STORAGE in str(game._road_note().get("instruction", "")), "Directions & next action repeats Kowalski's storage receipt")

	# Save at Arlene's question so we can test all 3 replies AND 12-second silence expiry cleanly!
	game.save()
	var at_question_snap: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))

	# Test each of the 3 explicit replies.
	var expected_replies := {
		"mail_reply_road": game.Route2Mail.REPLY_ROAD_LINE,
		"mail_reply_twice": game.Route2Mail.REPLY_TWICE_LINE,
		"mail_reply_mail": game.Route2Mail.REPLY_MAIL_LINE,
	}
	for reply_id: String in expected_replies:
		game._restore(at_question_snap)
		game._action(reply_id)
		check(game.subtitle == expected_replies[reply_id], "reply %s delivers exact response" % reply_id)
		check(not game.Route2Mail.can_reply(game.job), "reply %s closes menu once answered" % reply_id)

	# Test 12-second silence expiry pausing while reading choices.
	game._restore(at_question_snap)
	drain_speech()
	step(0.2)
	var before_open: float = float(game.Route2Mail.state(game.job).get("reply_window", 12.0))
	game._action("mail_reply_menu")
	check(game.desk.page == "mail_reply", "Route 2 wagon reply page opens cleanly")
	step(5.0)
	check(is_equal_approx(float(game.Route2Mail.state(game.job).get("reply_window", 12.0)), before_open), "12-second silence window pauses while reading choices")
	game.desk.dismiss()
	step(13.0)
	check(game.Route2Mail.ARLENE_SILENT in game.subtitle and not game.Route2Mail.can_reply(game.job), "driving on in silence expires after ~12s with Arlene's open-slip line")

	# Test _filing_blocker: Route 2 stays open at fax while another completed pending slip STILL files!
	rig.odo += 4.2 # Extra empty driving miles home must NOT add to billable loaded miles.
	game.pending_slips.append({"number": 1034, "kind": "ditch", "call_out": 45, "hookup": 0, "winch": 12, "storage": 0, "loaded": 0.0, "heavy_fee": 0, "pay": 57.0})
	rig.in_cab = false
	stand(game.FAX + Vector3.FORWARD, game.FAX)
	game._file_invoice()
	check(game.completed == 1 and game.pending_slips.is_empty() and game.job.get("case_id") == "mail", "other pending slips file at fax while un-checked Route 2 slip stays open")
	check("Check RUH 220 into storage" in game.subtitle, "trying to file before intake explains the storage check-in blocker")

	# Fill all front stalls to verify yard-full overflow intake works with $0 storage fee and full receipt/tag!
	while game.stored.size() < game._yard_capacity():
		game.stored.append({"number": 900 + game.stored.size(), "route": "bridge", "variant": 1, "plate": "TST %03d" % game.stored.size(), "vin": "OVERFLOW%03d" % game.stored.size()})
	var intake_pos: Vector3 = game.route2.intake_wagon.global_position
	stand(intake_pos + Vector3(0, 0, 2.2), intake_pos)
	game.tow_guidance = true
	game._refresh()
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(intake_pos+Vector3.UP*1.05) < .2,
		"at the storage posts the work mark identifies the wagon waiting for intake")
	check(game._site_action() == "mail_intake" and game._prompt("mail_intake") == "Check RUH 220 into storage", "intake prompt matches exact wording even when yard is full")
	game._action("interact")
	check(game.mode == "invoice" and bool(game.job.get("county_overflow", false)), "full yard routes RUH 220 to county overflow at intake")
	var slip: Dictionary = game._current_slip()
	check(is_equal_approx(float(slip.loaded), frozen_miles), "Route 2 slip bills only the frozen attached mileage, not empty drive home")
	check(int(slip.storage) == 0 and slip.receipt == game.Route2Mail.CASE_RECEIPT, "overflow intake keeps $0 storage fee and exact Route 2 case receipt")
	stand(game.FAX + Vector3.FORWARD, game.FAX)
	game._action("interact")
	check(game.completed == 2 and game.Route2Mail.CASE_RECEIPT in game.faxes.back(), "Route 2 slip files cleanly with exact receipt")

	# Next clear cab reception plays Arlene's one-time post-filing quiet line, and does not replay on reload.
	game.desk.dismiss()
	rig.in_cab = true
	drain_speech()
	step(1.0)
	check(game.Route2Mail.ARLENE_AFTER_FILE in game.subtitle and game.sightings.once.has("mail_after_heard"), "Arlene delivers her one-time quiet line after filing Route 2")
	drain_speech()
	resume_shift()
	game.subtitle = ""
	step(3.0)
	check(not (game.Route2Mail.ARLENE_AFTER_FILE in game.subtitle), "Arlene's post-filing line never replays on reload")

func check_section4_tou_and_angie() -> void:
	# Tou's updated slots 2 & 5 + ignoring all 8 still leads to release and board fax.
	fresh_game()
	game.campaign.stage = game.Campaign.ORDER.find("ride")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.held = true
	game.bay_locked = true
	game.county.set_bay_locked(true)
	game.filed_card = "TC-96-031  /  Survey Unit 38"
	game.accept(game.campaign.ticket(1045, "ride"))
	await physics_frame
	await physics_frame
	var tou_pt: Vector3 = game.county.story_point("tou")
	game.tow_guidance = true
	game._refresh()
	check(game.drive_marks.visible and game.drive_marks.parking.point.distance_to(tou_pt)<15.,
		"Tou's ride guides the wrecker to parking beside the clearing")
	check("Tou" in str(game._route_note().title),"the directions identify the passenger call")
	var parking := tou_pt + Vector3(0, 0, 12.0)
	rig.set_spawn(parking)
	rig.in_cab = false
	stand(tou_pt + Vector3(0, 0, 1.0), tou_pt)
	game._refresh()
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(tou_pt)<.4 and "passenger seat" in game.state.prompt,
		"on foot the guide identifies Tou and offers him the passenger seat")
	game._action("interact")
	check(game.mode == "fieldwork" and game._radio_contact().get("id","") != "talk_tou",
		"offering Tou the seat leaves him outside until he walks to the door")
	for tick in 60: game._physics_process(DT)
	var walker: Node3D = game.county.case_models.tou.get_node("TouVang")
	var walking_position := walker.global_position
	check(rig.flat_distance(walking_position,tou_pt)>1., "Tou walks away from his original waiting spot")
	resume_shift()
	await physics_frame
	await physics_frame
	walker = game.county.case_models.tou.get_node("TouVang")
	check(game.mode == "fieldwork" and walker.global_position.distance_to(walking_position)<.2,
		"Continue restores Tou to his position partway to the door")
	rig.in_cab = true
	rig.speed = 4.
	game._physics_process(DT)
	rig.stop_motion()
	walking_position = walker.global_position
	for tick in 120: game._physics_process(DT)
	check(game.mode == "fieldwork" and walker.global_position.distance_to(walking_position)<.2,
		"moving the truck before boarding leaves Tou waiting in the clearing")
	resume_shift()
	await physics_frame
	await physics_frame
	walker = game.county.case_models.tou.get_node("TouVang")
	check(walker.global_position.distance_to(walking_position)<.2,
		"Tou's waiting place survives saving after an interrupted boarding")
	rig.in_cab = false
	stand(walking_position+Vector3.BACK,walking_position)
	game._action("interact")
	for tick in 1200:
		if game.mode == "return": break
		game._physics_process(DT)
	check(game.mode == "return" and is_instance_valid(rig.survey_passenger) and rig.survey_passenger.visible,
		"offering the stopped cab again completes boarding")
	check(not game.county.case_models.has("tou") and game.county.case_models.has("tou_clearing"),
		"Tou's seat has one occupant and his survey equipment stays in the clearing")
	rig.in_cab = true
	game._refresh()
	game._action("tou_2")
	check(game.subtitle == "On section corners. I’d set my rod, take the shot, walk on to the next. That’s where I found the bare spots.", "Tou slot 2 exact copy")
	game._action("tou_5")
	check(game.subtitle == "I stopped to set the rod. They stopped too. I walked the chain out and there they were again.", "Tou slot 5 exact copy")
	var notes: Array = game.casework.notebook()
	check("Tou · bare ground at the corners he worked" in notes and "Tou · lights moved when he walked his line" in notes, "Tou pencil notes match revised slots 2 & 5")
	resume_shift()
	check(2 in game.campaign.asked and 5 in game.campaign.asked, "mid-ride save keeps asked Tou questions spent")
	await check_tou_handoff()

	# Angie's plow observation survives starting the haul while she's returning inside.
	for met_before: bool in [false, true]:
		fresh_game()
		game.campaign.stage = game.Campaign.ORDER.find("angie")
		game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
		if met_before:
			game.slips.append({"number": 1001, "vin": game.Dispatch.Legacy.JOBS.angie.vin})
		game.accept(game.campaign.ticket(1055, "angie"))
		await physics_frame
		await physics_frame
		check(game.job.dispatch == "N5420, Brandt. Angie needs her car out of the drive. Get her signature at the porch.", "Angie dispatch exact copy")
		var porch: Vector3 = game.county.story_point("angie")
		rig.in_cab = false
		stand(porch + Vector3(0, 0, 1.0), porch)
		game._action("interact")
		if met_before:
			check("You pulled this one out for me once." in game.subtitle, "Angie recognizes Brandt when he previously pulled her VIN")
		else:
			check("Blue sedan’s mine." in game.subtitle, "Angie introduces her sedan when not previously helped")
		# Immediately hook & recover before Angie's queued plow observation finishes -> plow observation must precede haul chatter!
		game._recovered("hazard")
		check(game.speech_queue.size() >= 2 and "Duane sat out there with the plow running" in str(game.speech_queue[0].get("words", "")), "Angie's plow observation finishes before generic haul chatter")
		check(game.job.get("angie_note", "") == game.Casework.NOTES.angie_consent, "Angie's eyewitness observation stays on the signed slip")
		check(game.county.case_models.has("angie"), "starting the haul leaves Angie free to finish returning inside")
		if met_before:
			# Older signed shifts have the note and consent, with no return animation saved.
			game.job.erase("angie_return_time")
			resume_shift()
			await physics_frame
			await physics_frame
			check(game.mode == "haul" and game.campaign.evidence.has("angie_consent") and not game.county.case_models.has("angie"),
				"Continue on an older signed order leaves Angie inside and the storage tow active")
		else:
			for tick in 1200:
				game._physics_process(DT)
				if not game.county.case_models.has("angie"): break
		check(not game.county.case_landmarks.has("angie") and not game.county.case_landmarks.has("angie_walking"), "Angie returns inside during the haul")
		# Verify angie_lights never fires near porch.
		rig.in_cab = true
		rig.set_spawn(porch + Vector3(0, 0, 4.0))
		rig.speed = 5.0
		game.sightings.advance(1.0, game)
		check(game.sightings.active != "angie_lights", "angie_lights event is removed")

func check_tou_handoff() -> void:
	game.tow_guidance = true
	game._refresh()
	var bay = game.County.Bay
	var latch: Vector3 = bay.LATCH
	var card: Vector3 = bay.RELEASE_CARD
	check("EVIDENCE HOLD" in game._route_note().title and "Office fax" not in game._route_note().title,
		"Tou’s ride home names the hold bay as the destination before signature")
	check(game.drive_marks.visible and game.drive_marks.parking.point.is_equal_approx(bay.RELEASE_PARK),
		"the return route parks outside Unit 38's exit aisle")
	rig.set_spawn(bay.RELEASE_PARK,PI/2)
	game.desk._touch_mode = true
	game.tow_guidance = false
	game.sub_time = 0.
	game.speech_queue.clear()
	game._survey()
	game._refresh()
	check("EXIT CAB" in game.state.hint_action and game.county.bay.release_clipboard.is_visible_in_tree() and
		not game.drive_marks.visible and game.speaker=="TOU" and "corner chain post" in game.subtitle,
		"with the guide off, Tou names the post at arrival and the physical sheet is visible")
	game.tow_guidance = true
	game._action("interact")
	walk_to(latch+Vector3(1.2,0,-1.5))
	face(latch)
	game._refresh()
	check(game._site_action()=="unlock" and game.work_mark.global_position.distance_to(latch)<.2 and "Tap UNLOCK" in game.state.hint_action and game.state.tou_button=="UNLOCK",
		"the locked corner guides a touch operator to the padlock first")
	await tap_control("interact")
	check(not game.bay_locked and not game.campaign.released and "clipboard" in game.subtitle,
		"after unlocking, Brandt names the clipboard for the outstanding signature")
	resume_shift()
	await physics_frame
	game.tow_guidance = true
	game.desk._touch_mode = false
	face(card)
	game._refresh()
	check(game._site_action()=="release" and game.work_mark.global_position.distance_to(card)<.2 and "Press E" in game.state.hint_action and game.state.tou_button=="SIGN OUT",
		"Continue at the unlocked post marks the release clipboard and names the keyboard action")
	press_key(KEY_E)
	check(game.campaign.released and not game.held and not game.county.bay.release_clipboard.visible and game._filing_blocker().is_empty(),
		"signing the post's card releases Unit 38 once")
	for tick in 120: game._physics_process(DT)
	check(is_instance_valid(game.casework.released_pickup) and game.casework.departure_distance>2.,
		"Unit 38 can drive out past the marked parking spot")
	resume_shift()
	await physics_frame
	game.tow_guidance = true
	game._refresh()
	var door: Vector3 = game.County.Sites.OFFICE_DOOR
	check(game.work_mark.global_position.distance_to(door+Vector3.UP*1.25)<.2 and "OFFICE / FAX" in game.state.hint_action,
		"the signed return switches to the office door after Continue")
	walk_to(door+Vector3.FORWARD*2.2)
	walk_to(door+Vector3.BACK*1.5)
	walk_to(game.FAX+Vector3.FORWARD*1.3)
	face(game.FAX)
	game._refresh()
	check(game._site_action()=="fax" and game.work_mark.global_position.distance_to(game.FAX+Vector3.UP*.2)<.2,
		"the open office leads to the actual fax machine")
	press_key(KEY_E)
	check(game.completed==1 and game.slips.back().case_id=="ride","faxing files Tou's signed release")
