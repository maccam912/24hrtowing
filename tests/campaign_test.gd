extends "res://tests/shift_test.gd"

# Drive the case from the radio to the fax. The rig tests cover the full
# winching and driving sequence, so repeat tows start at recovery or delivery.
const CHAPTERS := ["unit","farm","commission","bridge","mail","line","ride","angie"]
const INTERVALS := [5,6,5,7,6,8,5,6]

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.dispatch_seed = 22
	game._action("play")
	rig = game.rig
	visit_survey_turnout()
	check(game.survey.can_report_unit() and game._radio_contact().is_empty(), "early evidence waits for the first lead")
	for i in CHAPTERS.size():
		var id: String = CHAPTERS[i]
		check(game.campaign.chapter() == id, "next chapter " + id)
		for n in INTERVALS[i]:
			check(not game.campaign.due() and game._radio_contact().is_empty(), "no early lead for %s on ordinary slip %d" % [id, n+1])
			if n == INTERVALS[i]-1:
				check(game.state.story_next.begins_with("File 1 more regular job slip at"), "one more filed job unlocks the next lead")
			file_rotation()
			if id == "commission" and n == 1:
				check_legacy_progress()
		check(game.campaign.due() and game.Campaign.LEADS[id] in game.faxes.back(), "case lead arrives on its scheduled fax for " + id)
		if id == "ride":
			game.clear_speech_queue()
			game.sub_time = 0.
			game.sightings.advance(DT,game)
			check(game.subtitle == game.Campaign.SURVEY_RADIO[5] and game._radio_contact().get("id")=="take_detail",
				"dispatch confirms Tou only when Brandt can answer the pickup call")
		check(game.state.story_next == "A case lead is waiting. Check the cab radio.", "the story status directs the operator to the waiting lead")
		if id == "bridge":
			var lead_fax: String = game.faxes.back()
			file_rotation()
			check(game.campaign.chapter() == id and game.campaign.ordinary_since == INTERVALS[i], "deferred lead stays on the same chapter")
			check(game.faxes.has(lead_fax) and not game.Campaign.LEADS[id] in game.faxes.back(), "deferred lead is archived once")
			check(game.state.story_next == "A case lead is waiting. Check the cab radio.", "taking an extra rotation call leaves the story lead waiting")
		await process_frame
		if failures:
			break
		match id:
			"unit": file_unit()
			"farm": file_farm()
			_:
				if id == "line":
					check(game._radio_contact().is_empty(), "Alder Cut is held until drive chains are fitted")
					game._action("take_detail")
					check(game.mode == "available" and game.job.is_empty(), "cannot accept the icy corner check with bare tires")
					fit_equipment("chains")
				use_contact("take_detail")
				check(game.job.get("case_id") == id and game.mode == "fieldwork", "accepted " + id)
				if failures:
					break
				await follow_detail(id)
				file_at_office()
		check(game.slips.back().get("case_id") == id and game.campaign.ordinary_since == 0, "case slip advances exactly one chapter and resets its interval for " + id)
		if failures:
			break
	if not failures:
		check(game.completed == 57 and game.campaign.chapter().is_empty(), "48 scheduled ordinary calls, one deferred call, eight case slips")
		check("Lot 3 · WLP 504 · Hoffmann. County garage collected under sheriff’s order. Owner notice returned." in game.faxes.back() and game.slips.back().vin == game.Dispatch.Legacy.JOBS.angie.vin, "final fax and Angie's original identity on file")
		resume_shift()
		await process_frame
		check(game.state.story_status == "Story in progress" and "Esker Fuel & Food" in game.state.story_next and game.state.standstill_offer,
			"after filing the last case, Arlene offers the Esker Fuel & Food standstill on the cab radio")
		check(game.campaign.released and not game.held and "RELEASE" in game.filed_card, "released custody survives the ending")
		check(game.state.pencil_notes.has(game.Casework.NOTES.hoffmann_field) and game.state.pencil_notes.has(game.Casework.NOTES.angie_consent), "field evidence remains in the plat")
		check(game._radio_contact().is_empty() and not game.county.survey_pickup.visible, "settled case stays closed")
		check(not game.county.case_models.has("hoffmann_field") and game.county.case_models.auction_car.get_node("HoffmannSedan").get_meta("plate")=="WLP 504","the blue sedan leaves Lindquist's field once collected for auction")
		file_rotation()
		check(game.completed == 58 and not game.slips.back().has("case_id"), "ordinary dispatch pays after the last case")
	game.free()
	if not failures:
		print("CHECKS PASSED — eight paced county cases, physical evidence, deferred and resumed calls, Tou’s release and post-case rotation")
	quit(int(failures > 0))

func file_rotation() -> void:
	game.desk._activate("respond")
	check(game.mode == "fieldwork" and game.job.get("kind") in ["ditch","hazard","passenger"] and not game.job.has("case_id"), "radio accepted an ordinary recovery")
	if game.job.is_empty():
		return
	if game.campaign.chapter() == "ride":
		var filed: int = game.campaign.ordinary_since
		game.clear_speech_queue()
		game.sub_time = 0.
		rig.speed = 3.
		game.sightings.advance(DT,game)
		rig.stop_motion()
		if filed in [1,3]:
			check(game.subtitle == game.Campaign.SURVEY_RADIO[filed] and "Tou" not in game.subtitle,
				"a fragment comes through during rotation without confirming who it is")
			if filed == 1: resume_shift()
		else:
			check(game.current_speech_tag != "survey_radio", "the county stays off the air between fragments")
		check(not game.county.case_models.has("tou"),"the clearing stays vacant until the pickup can be taken")
	if game.job.kind == "passenger":
		var driver: Vector3 = rig.get_witness_position()
		rig.set_spawn(driver+Vector3(3,0,4))
		inspect_at("offer_ride",driver)
		for tick in 1200:
			if rig.phase == "passenger":
				break
			rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,false,DT)
		check(rig.phase == "passenger","passenger reaches the cab")
		rig.in_cab = true
		rig.set_spawn(game.Rides.target(game.job))
		game._action("interact")
		check(game.mode == "available","a stopped cab drops its passenger at the requested destination")
	else:
		game._recovered(game.job.kind)
	if game.mode == "haul":
		rig.odo += 1.2
		game._dropped()
	file_at_office()

func file_at_office() -> void:
	var before: int = game.completed
	rig.set_spawn(game.SPAWN,-PI/2)
	rig.in_cab = false
	stand(game.FAX+Vector3.FORWARD,game.FAX)
	game._action("interact")
	check(game.completed == before+1 and game.desk.page == "fax", "office filed service slip %d" % (before+1001))
	game.desk._activate("send_fax")
	check(game.completed == before+1 and game.slips.size() == game.completed, "fax cannot file the same slip twice")
	game.desk.dismiss()
	rig.in_cab = true
	game._refresh()

func use_contact(id: String) -> void:
	rig.in_cab = true
	game._refresh()
	game._action("radio")
	check(game.desk.page == "radio" and game._radio_contact().get("id") == id, "cab radio offers " + id)
	game.desk._activate(id)

func check_pencil_route() -> void:
	var guide = game.drive_marks
	var stakes: Vector3 = game.county.story_point("last_cap")
	check(guide.visible and guide.mesh.get_surface_count() == 1 and guide.path.size() > 1,
		"the pencil search draws cream driving marks")
	if not guide.visible: return
	var stop := Vector2(game.County.CaseSites.ALDER_X,stakes.z)
	check(guide.path[-1].distance_to(stop)<.1 and not guide.parking.reverse_in,
		"park on the logging road beside the pencil")
	for i in range(1,guide.path.size()):
		var point: Vector2 = guide.path[i]
		if point.y < -478:
			check(absf(point.x-stop.x)<1. and point.y <= guide.path[i-1].y,
				"the guide follows the open logging road north to the stakes")

func inspect_at(id: String, point: Vector3) -> void:
	rig.in_cab = false
	stand(point+Vector3(0,0,1),point)
	check(point.is_finite() and game._site_action() == id, "field interaction available at " + id)
	game._action("interact")

func check_work_mark(point: Vector3, label: String) -> void:
	game._refresh()
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(point) < .2, label)

func glass_lindquist_section() -> void:
	# Same stick channel used by the touch controls. Swipes use the ordinary
	# look calculation, with a smaller angle through the field glasses.
	game.desk.stick = Vector2.UP
	for tick in 96:
		game._physics_process(DT)
	game.desk.stick = Vector2.ZERO
	var height: float = game.casework.tower_height
	check(height > 3.0 and height < game.County.CaseSites.TANK_PLATFORM and not game.campaign.has_tower_note(),"the first rungs are climbed manually")
	resume_shift()
	game.tow_guidance = true
	var heading: float = rig.camera_yaw
	game._physics_process(DT)
	check(is_equal_approx(game.casework.tower_height,height) and rig.eyes.current,"continue on the same rung without moving")
	game.mouse_motion = Vector2(95,-120)
	game._physics_process(DT)
	check(rig.camera_yaw != heading and is_equal_approx(rig.foot.y,height),"free look does not move the operator off a rung")
	game.desk.stick = Vector2.UP
	for tick in 530:
		game._physics_process(DT)
	game.desk.stick = Vector2.ZERO
	check(game._site_action()=="tower_glass" and not game.campaign.has_tower_note(),"reaching the tank does not enter an observation")
	var ladder: Vector3 = game.county.story_point("tower_ladder")
	check_work_mark(ladder+Vector3(-.30,35.65,-.50), "the tower marker moves to the field glasses on the shelf")
	game._action("interact")
	check(game._site_action()=="tower_lower" and rig.eyes.fov < 15 and not game.campaign.has_tower_note(),"looking through glasses in the wrong direction leaves the notebook blank")
	var toward: Vector3 = rig.eyes.global_position.direction_to(game.county.story_point("hoffmann_field"))
	var yaw := atan2(-toward.x,-toward.z)
	var pitch := asin(toward.y)
	game.mouse_motion = Vector2(angle_difference(yaw,rig.camera_yaw),rig.camera_pitch-pitch) / (.0023*.19)
	game._physics_process(DT)
	check(game._site_action()=="tower_note" and not game.campaign.has_tower_note(),"aim at the blue sedan and lane before using the glasses to record it")
	resume_shift()
	game.tow_guidance = true
	check(game.casework.glasses and game._site_action()=="tower_note","the view and the unrecorded observation survive quitting on the landing")
	var car: Vector3 = game.county.story_point("hoffmann_field")
	var lane: Vector3 = game.county.surface_point(Vector3(car.x,0,game.county.HOFFMANN_LANE_END.y))
	check_work_mark(car.lerp(lane,.5), "through the glasses the marker frames the field car and the lit lane")
	game._action("interact")
	check_work_mark(ladder, "a recorded tower observation directs the climb back down")
	check(game.campaign.evidence.has("hoffmann_field") and game._site_action()=="tower_lower","deliberately record the sedan and lane once")
	game.desk.stick = Vector2.DOWN
	for tick in 510:
		game._physics_process(DT)
	game.desk.stick = Vector2.ZERO
	check(game.casework.tower_height < 0 and not game.casework.glasses and rig.eyes.current and rig.foot.y < 1 and rig.eyes.fov > 60,"climb down to the same ladder foot")

func check_legacy_progress() -> void:
	game.save()
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
	old.erase("campaign")
	for slip: Dictionary in old.slips:
		slip.erase("case_id")
	game._restore(old)
	check(game.campaign.chapter() == "commission" and game.campaign.ordinary_since == 2 and game.held, "legacy N5104 report and subsequent ordinary slips survive migration")
	game._refresh()

func file_unit() -> void:
	use_contact("report_unit")
	game._action("take_case")
	check(game.mode == "available" and game.job.is_empty(), "report is on file but the heavy order waits for a block")
	resume_shift()
	game._action("take_case")
	check(game.mode == "available" and game.job.is_empty(), "reloading a newly issued order cannot bypass its gear requirement")
	fit_equipment("snatch_block")
	use_contact("take_case")
	check(game.job.kind == "hold" and game.job.get("heavy_recovery", false),"deputy issued a heavy custody order")
	check("Directions & next action" in game.state.story_next, "the first custody ticket is an active case")
	game.tow_guidance = true
	game._refresh()
	check(game.drive_marks.visible and game.drive_marks.parking.point.distance_to(game.job.point) < 32.,
		"accepting the survey hold guides the wrecker back to Unit 38")
	var deputy: Vector3 = rig.get_witness_position()
	rig.in_cab = false
	stand(deputy+Vector3.BACK,deputy)
	check_work_mark(deputy+Vector3.UP*1.15, "the hold starts with Kowalski's signature")
	inspect_at("sign",deputy)
	game.desk.dismiss()
	check_work_mark(game.county.hold_tripod_point()+Vector3.UP*.84, "signing the custody card marks the survey tripod")
	inspect_at("tripod",game.county.hold_tripod_point())
	game._recovered("hold")
	game._dropped()
	rig.set_spawn(game.SPAWN,-PI/2)
	var latch: Vector3 = game.county.bay_latch_point()
	stand(latch+Vector3(1.1,0,-1.1),latch)
	check_work_mark(latch, "delivering Unit 38 marks the chain before the fax")
	game._action("interact")
	check(game.bay_locked and game.held, "Unit 38 secured before filing")
	file_at_office()
	inspect_at("unlock",latch)
	inspect_at("field",game.BAY)
	game.desk._activate("mark_sketch")
	game.desk.dismiss()
	rig.in_cab = true
	game._refresh()

func fit_equipment(id: String) -> void:
	rig.set_spawn(game.SPAWN,-PI/2)
	rig.in_cab = false
	stand(game.FAX+Vector3.FORWARD,game.FAX)
	game._refresh()
	game.desk.show_document("parts",game.state)
	var cash_before: float = game.account.cash
	game.desk._activate("buy_" + id)
	check(game.account.owns(id) and is_equal_approx(game.account.cash, cash_before - game.account.PRICES[id]), "county calls funded the purchase of " + id)
	game.desk.dismiss()
	rig.in_cab = true
	game._refresh()

func file_farm() -> void:
	use_contact("ask_farm")
	use_contact("take_case")
	game.tow_guidance = true
	game._refresh()
	check(game.drive_marks.visible and game.drive_marks.parking.point.distance_to(game.job.point) < 25.,
		"the accepted Hoffmann welfare check has a driving route")
	if game.drive_marks.visible:
		rig.set_spawn(game.drive_marks.parking.point)
	for id: String in ["house","farm_ring"]:
		var point: Vector3 = game.county.story_point(id)
		rig.in_cab = false
		stand(point+Vector3.BACK,point)
		check_work_mark(point, "the accepted Hoffmann visit marks " + id)
		inspect_at(id,point)
	check_work_mark(rig.cab_door_point(), "the completed Hoffmann inspection marks the cab for the report")
	rig.in_cab = true
	game._refresh()
	check(not game.drive_marks.visible and game._radio_contact().get("id") == "report_farm",
		"the road route clears when the operator can radio the Hoffmann report")
	use_contact("report_farm")
	check(game.state.story_next == "File your completed case slip at the yard fax.", "a reported field visit still needs its story slip filed")
	file_at_office()

func follow_detail(id: String) -> void:
	check(game._radio_contact().is_empty(), "taking the call alone cannot report " + id)
	match id:
		"commission":
			game.tow_guidance = true
			game._refresh()
			var ladder: Vector3 = game.county.story_point("tower_ladder")
			check(game.drive_marks.visible and game.drive_marks.parking.point.distance_to(ladder) < 25.,
				"the accepted commission drives to the Esker tower")
			if game.drive_marks.visible:
				rig.set_spawn(game.drive_marks.parking.point)
			rig.in_cab = false
			stand(ladder+Vector3.BACK,ladder)
			check_work_mark(ladder, "the tower approach marks its east ladder")
			inspect_at("tower_ladder",ladder)
			check_work_mark(ladder+Vector3.UP*game.County.CaseSites.TANK_PLATFORM, "on the ladder the marker indicates the catwalk")
			glass_lindquist_section()
		"bridge":
			check(game.job.get("recovery")=="ice" and game.rig.car.position.distance_to(Vector3(-477,-2,-135))<2,"the running sedan sits in the middle of the flowage")
			resume_shift()
			check(game.job.case_id==id and game.job.kind=="hazard" and is_instance_valid(rig.car),"reload retains the active physical case recovery")
			var car: Vector3 = rig.car.position
			rig.set_spawn(car+Vector3(0,0,10))
			rig.in_cab = false
			rig.phase = "at_lift"
			var panel: Vector3 = rig.panel_point()
			stand(panel-rig.truck.global_basis.x,panel)
			game._action("interact")
			check(rig.loaded and game.mode=="haul","the case vehicle goes on the wheel-lift")
			park_tow(game.YardDrop.STORAGE.center+Vector3(4,0,0),PI/2)
			panel = rig.panel_point()
			stand(panel-rig.truck.global_basis.x,panel)
			game._action("interact")
			check(game.mode=="invoice" and not rig.loaded,"case recovery requires a physical storage delivery")
			check(game.sightings.once.has("bridge_witness"),"delivering the flowage sedan records the storage witness")
			return
		"mail":
			inspect_at("carrier_prints",game.county.story_point("carrier_prints"))
			resume_shift()
			check(game.job.case_id==id and game.job.kind=="hazard" and is_instance_valid(rig.car),"reload retains the active Route 2 wagon")
			var car: Vector3 = rig.car.position
			var nose := Vector3.FORWARD.rotated(Vector3.UP, rig.car.rotation.y)
			rig.set_spawn(car - nose * 11.0, rig.car.rotation.y + PI)
			rig.in_cab = false
			rig.phase = "rigged"
			rig.line_end = rig.nearest_eyelet()
			var panel: Vector3 = rig.panel_point()
			stand(panel - rig.truck.global_basis.x, panel)
			for tick in 120:
				rig._winch(true, DT)
				game.route2.advance(DT, game, true)
				if game.Route2Mail.stage_of(game.job) == "broken_roll":
					break
			check(game.Route2Mail.stage_of(game.job) == "broken_roll","first winch pull snaps the rusty tow eye on RUH 220")
			for tick in 200:
				game.route2.advance(DT, game, true)
				if game.Route2Mail.stage_of(game.job) == "reconnect":
					break
			check(game.Route2Mail.stage_of(game.job) == "reconnect","wagon settles after rolling back from the broken eye")
			var sound_pt: Vector3 = rig.eyelet_point(rig.nearest_eyelet())
			stand(sound_pt + Vector3(0.0, 0.0, 0.7), sound_pt)
			game._action("interact")
			check(rig.phase == "rigged" and game.Route2Mail.stage_of(game.job) == "reconnected","Brandt reconnects to the sound tow point")
			rig.phase = "at_lift"
			panel = rig.panel_point()
			stand(panel-rig.truck.global_basis.x,panel)
			game._action("interact")
			check(rig.loaded and game.mode=="haul" and game.Route2Mail.stage_of(game.job)=="haul_attached","repaired wagon straps onto the wheel-lift")
			rig.in_cab = true
			rig.set_spawn(Vector3(400.0, 0.0, 295.0), 0.0)
			rig.speed = 6.0
			rig.odo += 1.4
			for tick in 600:
				rig.truck.position.z -= rig.speed * DT
				rig.car.position = rig.truck.to_global(Vector3(0.0, 0.0, 6.2))
				game.route2.advance(DT, game, true)
				if game.Route2Mail.stage_of(game.job) == "detaching_roll":
					break
			rig.stop_motion()
			check(game.Route2Mail.stage_of(game.job) == "detaching_roll" and not rig.loaded,"wagon releases while moving on the Kolpack straight")
			for tick in 240:
				game.route2.advance(DT, game, true)
				if game.Route2Mail.stage_of(game.job) == "waiting_approach":
					break
			var loose: Vector3 = rig.car.position
			rig.set_spawn(loose + Vector3(0.0, 0.0, 9.0), 0.0)
			rig.in_cab = false
			rig.phase = "cable"
			rig.foot = loose + Vector3(0.0, 0.0, 8.0)
			game.route2.advance(DT, game, true)
			for step in 45:
				rig.foot.z -= 0.14
				game.route2.advance(DT, game, true)
				if game.Route2Mail.stage_of(game.job) == "lifting":
					break
			check(game.Route2Mail.stage_of(game.job) == "lifting","approaching the loose wagon on foot triggers the lift")
			for tick in 260:
				game.route2.advance(DT, game, true)
				if game.Route2Mail.stage_of(game.job) == "intake_waiting":
					break
			check(game.Route2Mail.stage_of(game.job) == "intake_waiting" and is_instance_valid(game.route2.intake_wagon),"wagon arrives at STORAGE ahead of Brandt")
			rig.in_cab = false
			var intake_pos: Vector3 = game.route2.intake_wagon.global_position
			stand(intake_pos + Vector3(0.0, 0.0, 2.2), intake_pos)
			check(game._site_action() == "mail_intake","RUH 220 can be checked into storage at the amber posts")
			game._action("interact")
			check(game.mode=="invoice" and game.Route2Mail.stage_of(game.job)=="intake_done","checking RUH 220 into storage enters invoice mode")
			return
		"line":
			game._action("settings_tow_guidance")
			check_pencil_route()
			rig.set_spawn(Vector3(game.County.CaseSites.ALDER_X,0,-494),0.)
			resume_shift()
			await physics_frame
			await physics_frame
			# Cab preferences are separate from the shift in a test session.
			game.tow_guidance = true
			game._refresh()
			check_pencil_route()
			var stakes: Vector3 = game.county.story_point("last_cap")
			rig.set_spawn(game.drive_marks.parking.point,0.)
			rig.in_cab = false
			stand(stakes+Vector3.BACK,stakes)
			game._refresh()
			check(not game.drive_marks.visible and game.work_mark.visible and game.work_mark.position.distance_to(stakes)<.2,
				"the on-foot guide identifies the pencil at the stakes")
			inspect_at("last_cap",stakes)
			rig.in_cab = true
			game._refresh()
			check(not game.drive_marks.visible and "cab radio" in game._road_note().instruction,
				"observing the pencil clears the approach and gives the radio report")
		"ride":
			pick_up_tou()
			return
		"angie":
			await physics_frame
			await physics_frame
			var car: Vector3 = rig.car.position
			rig.set_spawn(car+Vector3(3,0,-9))
			rig.in_cab = false
			stand(car+Vector3(2,0,0),car)
			game._action("interact")
			check(rig.phase == "scene" and not game.campaign.evidence.has("angie_consent"), "cannot start rigging before getting the owner's signature")
			var porch: Vector3 = game.county.story_point("angie")
			var angie: Node3D = game.county.case_models.angie.get_node("AngieKraemer")
			var signing_position := angie.global_position
			inspect_at("angie",porch)
			check(game.campaign.evidence.has("angie_consent") and angie.is_inside_tree() and angie.is_visible_in_tree(),
				"Angie stays on the porch as she signs the storage order")
			if not angie.is_inside_tree(): return
			var signing_line: String = game.subtitle
			game._action("interact")
			check(game._site_action() != "angie_signed" and game.speaker == "ANGIE" and game.subtitle == signing_line,
				"a second press as Angie signs lets her finish speaking")
			for tick in 1200:
				game._physics_process(DT)
				if not angie.is_inside_tree() or angie.global_position.distance_to(signing_position) > .35: break
			check(angie.is_inside_tree() and angie.is_visible_in_tree() and angie.get_node("AnimationPlayer").current_animation == "walk",
				"the owner who signed turns and walks toward her front door")
			if not angie.is_inside_tree(): return
			var walking_position := angie.global_position
			check(walking_position.z < signing_position.z - .2, "Angie takes visible steps back toward the house")
			# Older rigs saved the case number on the ticket only.
			rig.vehicle_identity.erase("case_id")
			resume_shift()
			await physics_frame
			await physics_frame
			check(rig.vehicle_identity.get("case_id") == "angie", "the porch tow recovers its case identity when an older rig snapshot resumes")
			check(game.county.case_models.has("angie"), "Continue restores Angie partway through her walk")
			if not game.county.case_models.has("angie"): return
			angie = game.county.case_models.angie.get_node("AngieKraemer")
			check(angie.is_visible_in_tree() and angie.global_position.distance_to(walking_position) < .1,
				"Continue places Angie at the same spot on the porch")
			stand(porch+Vector3.BACK,porch)
			check(game._site_action() != "angie_signed", "the porch prompt waits while Angie is walking inside")
			rig.in_cab = false
			stand(car+Vector3(2,0,0),car)
			game._action("interact")
			check(rig.phase == "flared" and game.campaign.evidence.has("angie_consent"), "the tow unlocks while Angie is still walking")
			var door: Node3D = game.county.case_models.angie_house.get_node("FrontDoor")
			var entered_open_door := false
			for tick in 1200:
				game._physics_process(DT)
				if not game.county.case_models.has("angie"): break
				if angie.is_visible_in_tree() and absf(door.rotation.y) > PI*.33:
					if angie.global_position.z < door.global_position.z and absf(angie.global_position.x - porch.x) < .5:
						entered_open_door = true
			check(entered_open_door and not game.county.case_models.has("angie") and is_zero_approx(door.rotation.y),
				"Angie walks through the open doorway and the door closes behind her")
			inspect_at("angie_signed",porch)
			check("Signed storage order" in game.subtitle, "Brandt can read the signed order after Angie goes inside")
			rig.phase = "at_lift"
			var panel: Vector3 = rig.panel_point()
			stand(panel-rig.truck.global_basis.x,panel)
			game._action("interact")
			check(rig.loaded and rig.dropoff.sign == "STORAGE", "Angie's car is accepted as a storage tow")
			rig.odo += 2
			park_tow(game.YardDrop.STORAGE.center+Vector3(4,0,0),PI/2)
			panel = rig.panel_point()
			stand(panel-rig.truck.global_basis.x,panel)
			game._action("interact")
			check(game.mode == "invoice" and not rig.loaded, "yard panel receives Angie's sedan")
			return
	use_contact("report_detail")
	if id == "line":
		check("No voice yet" in game.subtitle and "Caller unknown" in game.pending_slips.back().receipt,
			"the pencil report and receipt agree that the signal cannot yet be identified")
	check(game.mode == "available" and game._radio_contact().is_empty(), "reporting " + id + " frees the rig without reoffering the same detail")

func wait_for_tou_to_board() -> void:
	for tick in 1200:
		if game.mode == "return": break
		game._physics_process(DT)
	check(game.mode == "return" and game.campaign.evidence.has("passenger"),
		"Tou finishes boarding before the ride home")

func pick_up_tou() -> void:
	var point: Vector3 = game.county.story_point("tou")
	inspect_at("tou",point)
	check(game.mode == "fieldwork", "Tou waits while the wrecker is still at the yard")
	rig.set_spawn(point+Vector3(0,0,8))
	inspect_at("tou",point)
	wait_for_tou_to_board()
	use_contact("talk_tou")
	check(game.desk.page == "passenger", "passenger questions open in the cab")
	game.desk._activate("tou_5")
	check(game.speaker == "TOU" and "walked the chain out" in game.subtitle, "Tou answers how the lights moved along his line")
	resume_shift()
	check(game.mode == "return" and game.campaign.asked == [5] and game._radio_contact().get("id") == "talk_tou", "resume keeps Tou on the ride and remembers the question")
	check(is_instance_valid(rig.survey_passenger) and rig.survey_passenger.is_visible_in_tree(), "Tou is physically in the passenger seat after resuming")
	rig.set_spawn(game.SPAWN,-PI/2)
	rig.in_cab = false
	stand(game.FAX+Vector3.FORWARD,game.FAX)
	game._action("fax")
	check(game.job.get("case_id") == "ride" and game.held, "the fax still requires the signed release")
	inspect_at("release",game.county.bay_latch_point())
	check(game.campaign.released and not game.held, "operator signed for Unit 38's release")
	check(is_instance_valid(game.casework.released_pickup),"Tou takes the same pickup out of the evidence bay")
	if is_instance_valid(game.casework.released_pickup):
		var bay: Vector3 = game.casework.released_pickup.position
		for n in 75:
			game.casework.advance_departure(.1)
		check(game.casework.released_pickup.position.distance_to(bay)>8,"the released pickup drives away under its running lights")
