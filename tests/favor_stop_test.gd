extends "res://tests/campaign_test.gd"

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.dispatch_seed = 84
	game._action("play")
	rig = game.rig
	game.desk._touch_mode = true
	game._action("toggle_lead")
	check(game.survey.tracked_lead.is_empty(),"the first memo must arrive before its stop can be marked")
	for i in 5:
		file_rotation()
	rig.in_cab = false
	game._refresh()
	game.desk.show_document("fax",game.state)
	await tap_control("toggle_lead")
	check(game.mode == "available" and game.job.is_empty() and game.survey.tracked_lead == "unit","the survey fax alone selects the unpaid visit")
	rig.in_cab = true
	game._refresh()
	check(not game.drive_marks.visible,"an unpaid visit respects the disabled guide")
	game._action("settings_tow_guidance")
	check_route_at(game.county.survey_door_point(),14.,"the unpaid survey fax")
	var talk_in: String = game._road_note().instruction
	check("left" in talk_in and "Swamp" in talk_in and "Section 3" in talk_in and "beacons" not in talk_in,
		"the survey radio gives the route from the gate through Swamp Road to the marked turnout")
	check(rig.beacon_target.distance_to(game.county.survey_pickup.position) < 7,"the tracked survey pickup drives the wrecker's proximity beacons")
	game._action("radio")
	await tap_control("respond")
	var original: Dictionary = game.job.duplicate(true)
	check(game.survey.tracked_lead == "unit" and rig.beacon_target.distance_to(game.county.survey_pickup.position) < 7,"the paying car waits while the selected stop stays on the proximity beacon")
	check_route_at(game.county.survey_door_point(),14.,"the survey turnoff while a tow is open")
	check("next stop is still Section 3 turnout" in game.subtitle,"accepting a paying contract acknowledges the selected unpaid stop")
	game._action("radio")
	await tap_control("toggle_lead")
	check(game.job == original and rig.beacon_target.is_equal_approx(rig.job_site),"deferring immediately restores the paying car's guidance")
	check_route_at(rig.job_site,40.,"the paying car after deferring the favor")
	game._action("radio")
	await tap_control("toggle_lead")
	resume_shift()
	# Test mode starts each new game with default cab settings.
	game._action("settings_tow_guidance")
	check(game.survey.tracked_lead == "unit" and game.job.vin == original.vin and game.job.number == original.number and rig.job_site.is_equal_approx(original.point) and rig.beacon_target.distance_to(game.county.survey_pickup.position) < 7,"resume retains both destinations and the selected stop")
	check_route_at(game.county.survey_door_point(),14.,"the survey stop after continuing on a paid ticket")
	rig.set_spawn(game.county.survey_point+Vector3(0,0,9))
	check(rig.beacons_active(),"approaching the tracked unpaid stop flashes the wrecker's beacons")
	var lettering: Label3D = game.county.survey_pickup.get_node("DriverDoor/UnitNumber")
	await process_frame
	rig.in_cab = false
	stand(game.county.survey_point+Vector3(-4,0,2),lettering.global_position)
	check_mark_at(lettering.global_position,"the printed number on the open survey truck door")
	var frame = game.work_mark
	var clear_area: Vector2 = (frame.texture.get_size()-Vector2(6,6))*frame.pixel_size
	var ink: AABB = lettering.get_aabb()
	check(ink.size.x > 0. and frame.global_basis.is_equal_approx(lettering.global_basis) and
		clear_area.x > ink.size.x and clear_area.y > ink.size.y,"the close-up bracket corners sit outside both printed lines")
	inspect_at("unit",game.county.survey_door_point())
	check("prints north" in hint_text(),"the door inspection leads to the boot prints")
	check_mark_at(game.county.rod_case_point(),"the rod case at the end of the footprints")
	inspect_at("rod",game.county.rod_case_point())
	check("cab" in hint_text(),"both observations point back to the radio")
	check_mark_at(rig.cab_door_point(),"the cab door for the survey radio report")
	rig.in_cab = true
	game._refresh()
	check("Report" in game._road_note().instruction,"talk-in calls for the report from anywhere")
	check(not game.drive_marks.visible and game.state.guide_radio,"the radio is marked when both observations are ready")
	var visit: Dictionary = game.CountyVisits.offer(0,game.slips.slice(0,4),20,-1)
	game.accept(visit)
	check(game._radio_contact().get("id") == "report_unit","the tracked unit report can be made with a paid visit open")
	game.accept(original)
	var balance: float = game.account.cash
	game._action("radio")
	await tap_control("report_unit")
	check(game.survey.tracked_lead.is_empty() and game.survey.pending_order() == "hold" and game.job.vin == original.vin and rig.beacon_target.is_equal_approx(rig.job_site),"the report returns guidance to the original paying ticket")
	check(not game.state.guide_radio,"the radio mark clears after the unit report")
	check_route_at(rig.job_site,40.,"the paying job after the unit report")
	check(game.completed == 5 and game.pending_slips.is_empty() and game.account.cash == balance,"the favor creates no paid slip")
	if failures == 0:
		await check_later_leads()
	if failures == 0:
		check_standalone_farm()
		check_required_equipment()
	game.free()
	if failures == 0:
		print("CHECKS PASSED — unpaid fax and radio stops, simultaneous paid work, field inspections, directions, markers and cold resume")
	quit(int(failures > 0))

func check_route_at(at: Vector3, reach: float, description: String) -> void:
	var guide = game.drive_marks
	check(guide.visible and guide.mesh.get_surface_count() == 1 and guide.path.size() >= 2 and
		guide.path[-1].distance_to(Vector2(at.x,at.z)) < reach,"cream road arrows to " + description)

func check_mark_at(at: Vector3, description: String) -> void:
	game._refresh()
	check(game.work_mark.visible and game.work_mark.global_position.distance_to(at) < .13,
		"cream on-foot marker at " + description)

func check_standalone_farm() -> void:
	game.job = {}
	game.mode = "available"
	rig.end_job()
	game.campaign.stage = game.Campaign.ORDER.find("farm")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.survey.notes.erase("house")
	game.survey.notes.erase("farm_ring")
	game.survey.hold_order = "filed"
	game.survey.tracked_lead = ""
	game.tow_guidance = true
	game._action("toggle_lead")
	rig.set_spawn(Vector3(429,0,336),-PI/2)
	inspect_at("house",game.county.story_point("house"))
	inspect_at("farm_ring",game.county.story_point("farm_ring"))
	check_mark_at(rig.cab_door_point(),"the cab for a stand-alone Hoffmann report")
	rig.in_cab = true
	game._refresh()
	check(not game.drive_marks.visible and game.state.guide_radio,"the selected unpaid Hoffmann check stays on the radio through the report")
	use_contact("report_notes")
	check(game.survey.tracked_lead.is_empty() and not game.state.guide_radio,"the radio marker clears after the Hoffmann report")
	check_route_at(game.County.Sites.OFFICE_DOOR,10.,"the office to file the report")

func check_required_equipment() -> void:
	game.campaign.stage = game.Campaign.ORDER.find("line")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.campaign.evidence.erase("last_cap")
	game.account.equipment.erase("chains")
	game._action("toggle_lead")
	check_route_at(game.County.Sites.OFFICE_DOOR,10.,"the parts counter for the missing tire chains")
	rig.in_cab = false
	stand(game.FAX,game.FAX+Vector3.FORWARD)
	check_mark_at(game.FAX+Vector3.UP*.2,"the office counter that fits the chains")
	rig.set_spawn(game.SPAWN,-PI/2)
	game.fleet.receive(rig)
	game.fleet.switch_trucks(game)
	game.campaign.stage = game.Campaign.ORDER.find("bridge")
	game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
	game.survey.tracked_lead = ""
	game._action("toggle_lead")
	check_route_at(game.County.Sites.OFFICE_DOOR,10.,"the yard to collect the wrecker for the flowage")
	rig.in_cab = false
	stand(game.fleet.door()+Vector3.LEFT,game.fleet.door())
	check_mark_at(game.fleet.door(),"the parked wrecker for the selected heavy call")

func check_later_leads() -> void:
	for id: String in ["farm","commission","mail","line","bridge","ride","angie"]:
		game.campaign.stage = game.Campaign.ORDER.find(id)
		game.campaign.ordinary_since = game.Campaign.GAPS[game.campaign.stage]
		game.survey.hold_order = "filed"
		if id == "line":
			game.account.equipment["chains"] = true
		game.sync_survey_scene()
		rig.in_cab = true
		game.tow_guidance = true
		game._refresh()
		var slip := int(game.job.number)
		game._action("radio")
		await tap_control("toggle_lead")
		check(game.survey.tracked_lead == id,"can track current lead for " + id)
		if id in ["bridge","ride","angie"]:
			check(rig.beacon_target.is_equal_approx(rig.job_site) and "finish slip" in hint_text(),"paid-only lead directs the player to clear the active ticket")
			game._action("toggle_lead")
			continue
		check(rig.beacon_target.is_finite() and not rig.beacon_target.is_equal_approx(rig.job_site),"the unpaid field stop drives the proximity beacons for " + id)
		var field_site: String = game.casework.lead_site()
		var field_at: Vector3 = game.county.story_point(field_site)
		check_route_at(field_at,47.,"the tracked " + id + " visit")
		match id:
			"farm":
				inspect_at("house",game.county.story_point("house"))
				check_mark_at(game.county.story_point("farm_ring"),"the Hoffmann driveway ring")
				inspect_at("farm_ring",game.county.story_point("farm_ring"))
			"commission":
				inspect_at("tower_ladder",game.county.story_point("tower_ladder"))
				glass_lindquist_section()
			"mail":
				rig.in_cab = false
				stand(game.county.story_point("mailboxes"),field_at)
				check_mark_at(field_at,"the final Route 2 footprint")
				inspect_at("carrier_prints",field_at)
			"line":
				check_pencil_route()
				check("N5420" in game._road_note().instruction,"the marked logging-road entrance is named on the talk-in")
				rig.set_spawn(Vector3(441,0,-495))
				check("stakes north" in game._road_note().instruction and "beacons" not in game._road_note().instruction,"after the marked entrance, the talk-in follows the stakes ahead")
				rig.set_spawn(game.county.story_point("last_cap")+Vector3(0,0,5))
				check("corner cap" in game._road_note().instruction,"arriving at the last stake gives the on-foot instruction")
				inspect_at("last_cap",game.county.story_point("last_cap"))
				rig.in_cab = true
				game._refresh()
				check(game.drive_marks.visible and rig.flat_distance(game.drive_marks.parking.point,rig.job_site)<40.,
					"finishing the pencil favor restores the cream route to the paying pickup")
		check(game.survey.tracked_lead.is_empty() and rig.beacon_target.is_equal_approx(rig.job_site),"a completed stop restores the original guide for " + id)
		check(game.job.number == slip and game.completed == 5,"unpaid observation preserves the paying ticket for " + id)
		if id in ["farm","commission","line"]:
			check_report_from_notebook(id)

func check_report_from_notebook(id: String) -> void:
	game.save()
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(game.saved_data))
	game._recovered(game.job.kind)
	if game.mode == "haul":
		game._dropped()
	file_at_office()
	var filed: int = game.completed
	check(game._radio_contact().get("id") == "report_notes","the completed visit can be reported without driving back to " + id)
	use_contact("report_notes")
	game._action("report_notes")
	check(game.mode == "available" and game.pending_slips.size() == 1 and game.pending_slips[0].case_id == id,"the radio acknowledgment records exactly one field report for " + id)
	file_at_office()
	check(game.completed == filed+1 and game.campaign.chapter() != id,"faxing the report pays and advances " + id)
	game._restore(snapshot)
	game._refresh()
