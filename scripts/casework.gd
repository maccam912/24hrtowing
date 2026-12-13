extends RefCounted

const Campaign := preload("res://scripts/county_case.gd")
const Sites := preload("res://scripts/county_case_sites.gd")
const Parking := preload("res://scripts/tow_parking.gd")
const PassengerWalk := preload("res://scripts/passenger_walk.gd")
const TOU_BOARDING_RANGE := 23.0
const ANGIE_ENTER_AT := 7.85
const ANGIE_INSIDE_AT := 10.0
const ANGIE_DOOR_SHUT := 11.0
const GLASSES_SEARCH_FOV := 11.0
const GLASSES_DETAIL_FOV := 1.8
const GLASSES_LOOK_SCALE := 0.19
const PROMPTS := {
	"tower_ladder":"Take hold of the Esker tank ladder", "tower_off":"Step off the ladder",
	"tower_glass":"Raise the field glasses", "tower_lower":"Lower the glasses", "tower_note":"Note the car and the lane",
	"carrier_prints":"Look at the last footprint", "last_cap":"Brush the snow off Tou’s pencil",
	"tou":"Offer Tou the passenger seat", "release":"Countersign Unit 38’s release",
	"angie":"Speak to Angie at the porch", "angie_signed":"Check Angie’s signed order",
}
const NOTES := {
	"hoffmann_field":"Esker tank · blue sedan in the stubble, lights aimed at N5104",
	"carrier_prints":"Route 2 · one set of prints quits mid-stride",
	"last_cap":"Alder Cut · Tou’s pencil at the striped stakes",
	"passenger":"T. Vang · bare ground, warm thermos, one cheek sunburned",
	"release":"TC-96-031 · Unit 38 released to T. Vang", "angie_consent":"N5420 · Angie signed for storage. Lights moved when the plow pulled out.",
}
const INSPECTIONS := {
	"carrier_prints":"Left boot. Toe dug in like she was taking the next step. Smooth snow from here to the fence.",
	"last_cap":"S3 NW / 1936. Tou’s pencil is lying across the cap. I can see each flake in the headlights, hanging there.",
}
var game
var campaign: Campaign
# A negative height puts Brandt back on foot. The same camera turns on every rung.
var tower_height := -1.0
var glasses := false
var usual_far := 570.0
var released_pickup: Node3D
var departure_path := Curve3D.new()
var departure_distance := 0.0
var departure_speed := 0.0
var tou_walk: PassengerWalk

func _init(owner_game: Node, county_case: Campaign) -> void:
	game = owner_game
	campaign = county_case

func advance_survey_radio() -> void:
	if campaign.chapter() not in ["line","ride"] or not game.rig.in_cab or game.speech_busy():
		return
	if game.fuel_can.en_route() or game.rig.fuel <= 0.0 or game.job.has("case_id"):
		return
	var progress := 0
	if campaign.chapter() == "ride" and campaign.due():
		if game.mode != "available": return
		progress = 5
	elif game.mode in ["fieldwork","haul"] and not game.rig.is_stopped():
		# A driver can take the next call without first faxing the pencil
		# or a batch of completed field jobs. Only the pickup needs a filed lead.
		var count := campaign.ordinary_since if campaign.chapter() == "ride" else -1
		for slip: Dictionary in game.pending_slips:
			if slip.get("case_id") == "line": count = 0
			elif count >= 0 and not slip.has("case_id"): count += 1
		if count >= 3: progress = 3
		elif count >= 1: progress = 1
	if progress <= int(campaign.evidence.get("survey_radio",0)): return
	campaign.evidence.survey_radio = progress
	game.queue_speech("DISPATCH",Campaign.SURVEY_RADIO[progress],true,true,.35,"survey_radio")
	game.save()

func contact() -> Dictionary:
	var id := campaign.chapter()
	if game.mode == "available" and game.case_due() and Campaign.DETAILS.has(id):
		return {"id":"take_detail","label":Campaign.DETAILS[id].label}
	if game.job.get("case_id","") == "ride" and campaign.evidence.has("passenger") and not campaign.released:
		return {"id":"talk_tou","label":"Talk to Tou"}
	if game.mode == "fieldwork" and ready_to_report():
		return {"id":"report_detail","label":"Report the field car" if id == "commission" else "Call in Tou’s pencil"}
	return {}

func ready_to_report() -> bool:
	return not report_label(game.job.get("case_id","")).is_empty()

func accepted_stop() -> String:
	if game.mode != "fieldwork":
		return ""
	match game._current_case_id():
		"farm": return "radio" if not report_label("farm").is_empty() else "house"
		"commission": return "radio" if campaign.has_tower_note() else "tower_ladder"
		"line": return "radio" if campaign.evidence.has("last_cap") else "last_cap"
	return ""

func report_label(chapter: String) -> String:
	match chapter:
		"farm":
			if game.survey.notes.has("house") and game.survey.notes.has("farm_ring"):
				return "Report the empty Hoffmann place"
		"commission":
			if campaign.has_tower_note():
				return "Report the field car"
		"line":
			if campaign.evidence.has("last_cap"):
				return "Call in Tou’s pencil"
	return ""

# These observations are possible on the same trip as an ordinary call. A tow,
# passenger or custody transfer still needs its own dispatch ticket.
func lead_site() -> String:
	match campaign.chapter():
		"unit":
			if not game.survey.unit_reported and game.survey.hold_order.is_empty() and not game.survey.can_report_unit():
				return "survey_pickup"
		"farm":
			if not game.survey.notes.has("house") or not game.survey.notes.has("farm_ring"):
				return "house"
		"commission":
			if not campaign.has_tower_note():
				return "tower_ladder"
		"mail":
			if not campaign.evidence.has("carrier_prints"):
				return "carrier_prints"
		"line":
			if game.account.owns("chains") and not campaign.evidence.has("last_cap"):
				return "last_cap"
	return ""

func lead_label() -> String:
	match campaign.chapter():
		"unit": return "Section 3 turnout" if game.survey.hold_order.is_empty() else "Unit 38 evidence hold"
		"farm": return "N5104 Kolpack"
		"line": return "N5420 on Alder Cut"
	return str(Campaign.DETAILS.get(campaign.chapter(),{}).get("landmark",""))

func lead_point(site_id: String) -> Vector3:
	match site_id:
		"survey_pickup": return game.county.resolve_point(game.county.survey_point) + Vector3(-3.6,0,3.4)
		"house": return game.county.story_point("house") + Vector3(-2.8,0,4.0)
		"tower_ladder": return game.county.story_point("tower_ladder") + Vector3(2.6,0,1.8)
		"carrier_prints": return game.county.story_point("mailboxes") + Vector3(-1.5,0,3.4)
		"last_cap": return Vector3(Sites.ALDER_X-4.2,0,-466)
	return Vector3.INF

# A selected observation can interrupt another ticket without changing that ticket's rig or phase.
func guided_stop() -> String:
	if tower_height >= 0.0 and campaign.has_tower_note():
		return "tower_ladder"
	if not game.survey.tracked_lead.is_empty():
		var field_stop := lead_site()
		if not field_stop.is_empty():
			return field_stop
		if game.survey.tracked_lead == "unit" and game.survey.can_report_unit():
			return "radio"
		if game.mode == "available":
			if game.case_needs_wrecker(): return "wrecker"
			return "radio" if game.case_lock().is_empty() else "parts"
	return accepted_stop()

func stop_parking(stop: String) -> Dictionary:
	match stop:
		"survey_pickup":
			# Pull alongside the turnout while leaving the door and boot prints clear.
			return Parking.pose(game.county.resolve_point(game.county.survey_point) + Vector3(-4,0,6),Vector3.RIGHT)
		"house","carrier_prints":
			return Parking.pose(Vector3(429,0,336),Vector3.RIGHT)
		"tower_ladder":
			return Parking.pose(Vector3(34,0,-65.9),Vector3.RIGHT)
		"last_cap":
			var stakes: Vector3 = game.county.story_point("last_cap")
			return Parking.pose(Vector3(Sites.ALDER_X,0,stakes.z),Vector3.FORWARD)
		"parts","wrecker":
			return Parking.office()
	return {}

func stop_target(stop: String) -> Vector3:
	var rig = game.rig
	var target := Vector3.INF
	match stop:
		"survey_pickup":
			target = game.county.rod_case_point() if game.survey.notes.has("unit") else game.county.survey_door_point()
		"house":
			if not game.survey.notes.has("house"):
				target = game.county.story_point("house")
			elif not game.survey.notes.has("farm_ring"):
				target = game.county.story_point("farm_ring")
		"tower_ladder":
			if tower_height >= 0.0: return tower_mark()
			target = game.county.story_point("tower_ladder")
		"carrier_prints","last_cap":
			target = game.county.story_point(stop)
		"wrecker":
			target = game.fleet.door()
		"parts":
			if game.County.Sites.inside_office(rig.foot):
				return game.FAX + Vector3.UP*.2
			target = game.County.Sites.OFFICE_DOOR + Vector3.UP*1.25
	# When the next step is on the radio, or still a drive away, show how to reach the cab.
	if target.is_finite() and rig.flat_distance(rig.foot,target) < 85.0:
		return target
	if game.County.Sites.inside_office(rig.foot):
		return game.County.Sites.OFFICE_DOOR + Vector3.UP*1.25
	return rig.cab_door_point()

func lead_instruction() -> String:
	var chapter := campaign.chapter()
	if chapter == "unit" and game.survey.hold_order.is_empty():
		return game.survey.stop_instruction(game.rig.in_cab)
	match lead_site():
		"house":
			return "Check the open door at N5104 Kolpack." if not game.survey.notes.has("house") else "Inspect the bare ring in the Hoffmanns’ drive."
		"tower_ladder": return "Climb the ladder on the east leg of the Esker tank and look past the Lindquist fence."
		"carrier_prints": return "At the Route 2 boxes, follow the prints into the field. Examine the last footprint."
		"last_cap": return "Follow Alder Cut north beyond N5420 on chains. Check the striped stakes for Tou’s pencil."
	if chapter == "line" and not game.account.owns("chains"):
		return campaign.equipment_note()
	if not report_label(chapter).is_empty():
		if game.mode == "available":
			return "Your observations are in the notebook. Call in your report on the cab radio."
		return "Your observations are in the notebook. Finish slip %04d, then radio in the report." % int(game.job.number)
	if game.mode != "available":
		return "Finish slip %04d, then call dispatch for %s." % [int(game.job.number),lead_label()]
	if not game.case_lock().is_empty():
		return game.case_lock()
	return "Use the cab radio to take the county assignment for %s." % lead_label()

func tower_available() -> bool:
	return game.county.case_landmarks.has("hoffmann_field") or game.county.case_landmarks.has("auction_car")

func returning_tou() -> bool:
	return game.job.get("case_id") == "ride" and game.mode in ["return","invoice"] and not campaign.released

func tou_at_yard() -> bool:
	var truck: Vector3 = game.rig.get_truck_position()
	return game.county.inside_yard_gate(Vector2(truck.x,truck.z)) or (not game.rig.in_cab and
		truck.distance_to(game.BAY)<60. and game.rig.flat_distance(game.rig.foot,game.county.bay_latch_point())<12.)

func tou_release_instruction() -> String:
	var rig = game.rig
	if not tou_at_yard():
		return "Bring Tou back to Brandt’s yard. Park outside EVIDENCE HOLD beside the office."
	if rig.in_cab:
		var exit_cab := "Tap EXIT CAB" if game.desk.is_touch_mode() else "Press E to step out"
		if not rig.is_stopped():
			return "Stop outside EVIDENCE HOLD. Leave the bay entrance clear for Tou’s pickup."
		return "%s. Walk to the chain post at the corner of EVIDENCE HOLD nearest the office." % exit_cab
	if game.bay_locked:
		if not game.is_facing(game.county.bay_latch_point(),3.):
			return "Walk to the EVIDENCE HOLD chain post nearest the office and face the padlock."
		return "Tap UNLOCK to open the chain." if game.desk.is_touch_mode() else "Press E to unlock the chain."
	if not game.is_facing(game.County.Bay.RELEASE_CARD,3.):
		return "Face the UNIT 38 release clipboard above the padlock on the corner post."
	return "Tap SIGN OUT to release Unit 38 to Tou." if game.desk.is_touch_mode() else "Press E to sign Unit 38 out to Tou."

func site() -> String:
	if tower_height >= 0.0:
		return tower_action()
	if tower_available() and game.is_facing(game.county.story_point("tower_ladder"),3.2):
		return "tower_ladder"
	var id: String = game.job.get("case_id","")
	if returning_tou() and tou_at_yard():
		if game.bay_locked and game.is_facing(game.county.bay_latch_point(),3.):
			return "unlock"
		if not game.bay_locked and game.is_facing(game.County.Bay.RELEASE_CARD,3.):
			return "release"
	if not game.survey.tracked_lead.is_empty():
		var stop := lead_site()
		if stop in ["carrier_prints","last_cap"] and game.is_facing(game.county.story_point(stop),3.3):
			return stop
	if game.mode != "fieldwork":
		return ""
	if id == "ride":
		var tou := _tou_figure()
		if is_instance_valid(tou) and not game.job.has("tou_boarding") and game.is_facing(tou.global_position + Vector3.UP,3.3):
			return "tou"
		return ""
	var item: String = {"mail":"carrier_prints","line":"last_cap","angie":"angie"}.get(id,"")
	if item.is_empty():
		return ""
	if item == "angie" and campaign.evidence.has("angie_consent"):
		if game.job.has("angie_return_time") or (game.speaker == "ANGIE" and game.protected_sub):
			return ""
		return "angie_signed" if game.is_facing(game.county.story_point("angie"),3.3) else ""
	if campaign.evidence.has(item):
		return ""
	return item if game.is_facing(game.county.story_point(item),3.3) else ""

func tower_action() -> String:
	if tower_height == 0.0:
		return "tower_off"
	if tower_height < Sites.TANK_PLATFORM:
		return ""
	if not glasses:
		return "tower_glass"
	if not campaign.has_tower_note() and field_in_glass():
		return "tower_note"
	return "tower_lower"

func _lit_lane(sedan: Vector3) -> Vector3:
	return game.county.surface_point(Vector3(sedan.x,0,game.county.HOFFMANN_LANE_END.y))

func tower_mark() -> Vector3:
	var ladder: Vector3 = game.county.story_point("tower_ladder")
	if tower_height < 0.0 or campaign.has_tower_note():
		return ladder
	if tower_height < Sites.TANK_PLATFORM:
		return ladder + Vector3.UP * Sites.TANK_PLATFORM
	if not glasses:
		# The field glasses rest on the shelf at the east service landing.
		return ladder + Vector3(-.30,35.65,-.50)
	var sedan: Vector3 = game.county.story_point("hoffmann_field")
	return sedan.lerp(_lit_lane(sedan), .5)

func _detail_fov(camera: Camera3D) -> float:
	# Leave enough horizontal room for the lane when the viewport is narrow.
	var aspect := camera.get_viewport().get_visible_rect().size.aspect()
	return maxf(GLASSES_DETAIL_FOV, 2.5 / aspect)

func field_in_glass() -> bool:
	if not glasses or tower_height != Sites.TANK_PLATFORM or not game.county.case_landmarks.has("hoffmann_field"):
		return false
	var camera: Camera3D = game.rig.get_camera()
	if camera.fov > _detail_fov(camera) + 0.3:
		return false
	var sedan: Vector3 = game.county.story_point("hoffmann_field")
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var lens := Rect2(viewport_size * Vector2(.06,.20), viewport_size * Vector2(.88,.60))
	# Both ends of the sightline must fit inside the eyecups.
	for point: Vector3 in [sedan, _lit_lane(sedan)]:
		if camera.is_position_behind(point) or not lens.has_point(camera.unproject_position(point)):
			return false
	return true

func mount_tower(height: float = 0.0, raised: bool = false) -> void:
	var camera: Camera3D = game.rig.get_camera()
	usual_far = camera.far
	camera.far = 1100.0
	tower_height = clampf(height,0.0,Sites.TANK_PLATFORM)
	glasses = raised and tower_height == Sites.TANK_PLATFORM
	_place_climber()
	game.rig.update_eyes()
	apply_glasses()

func climb(axis: float, dt: float) -> void:
	if tower_height < 0.0 or absf(axis) < .12:
		return
	var next := clampf(tower_height-clampf(axis,-1.0,1.0)*dt*4.2,0.0,Sites.TANK_PLATFORM)
	if next == 0.0 and axis > 0:
		leave_tower()
		game.save()
		return
	if next == tower_height:
		return
	if next == Sites.TANK_PLATFORM:
		game.show_message("BRANDT","Made the catwalk. Lindquist’s fence and the Hoffmann lane are southeast, past the dairy silos.")
	tower_height = next
	glasses = false
	_place_climber()

func _place_climber() -> void:
	var ladder: Vector3 = game.county.story_point("tower_ladder")
	game.rig.foot = Vector3(ladder.x+.58,tower_height,ladder.z)

func apply_glasses() -> void:
	if not glasses:
		return
	var camera: Camera3D = game.rig.get_camera()
	var fov := GLASSES_SEARCH_FOV
	if game.county.case_landmarks.has("hoffmann_field"):
		var sedan: Vector3 = game.county.story_point("hoffmann_field")
		var sightline := camera.global_position.direction_to(sedan.lerp(_lit_lane(sedan),.5))
		var off_center := rad_to_deg((-camera.global_basis.z).angle_to(sightline))
		# Open up for a sweep of the county, then magnify as the player centers the field.
		fov = lerpf(_detail_fov(camera),GLASSES_SEARCH_FOV,smoothstep(.8,5.0,off_center))
	camera.fov = fov

func glasses_look_scale() -> float:
	return GLASSES_LOOK_SCALE * game.rig.get_camera().fov / GLASSES_SEARCH_FOV

func leave_tower() -> void:
	if tower_height < 0.0:
		return
	tower_height = 0.0
	_place_climber()
	tower_height = -1.0
	glasses = false
	game.rig.update_eyes()
	game.rig.get_camera().far = usual_far

func tower_instruction() -> String:
	var controls := "Push the thumb pad up or down" if game.desk.is_touch_mode() else "Hold W to climb or S to descend"
	if tower_height < Sites.TANK_PLATFORM:
		return controls + ". Let go of the control to rest on a rung."
	if campaign.has_tower_note():
		return "The field car is in your field notes. Climb down to the cab when you’re ready."
	return "Look southeast past the dairy silos. Raise the field glasses and frame the headlights by the Hoffmann lane."

func inspect(item: String) -> void:
	if INSPECTIONS.has(item):
		campaign.evidence[item] = game.rig.odo
		game.finish_favor("mail" if item == "carrier_prints" else "line")
		game.show_message("BRANDT",INSPECTIONS[item])
	elif item == "tower_ladder":
		mount_tower()
	elif item == "tower_off":
		leave_tower()
	elif item in ["tower_glass","tower_lower"]:
		glasses = item == "tower_glass"
		game.rig.update_eyes()
		apply_glasses()
	elif item == "tower_note" and field_in_glass():
		campaign.evidence["hoffmann_field"] = game.rig.odo
		game.finish_favor("commission")
		game.show_message("BRANDT","Blue sedan in the stubble. Its lights reach the Hoffmann lane. Fence is still up between them.")
	elif item == "tou":
		_offer_tou_ride()
	elif item == "release":
		campaign.evidence["release"] = game.rig.odo
		campaign.released = true
		game.held = false
		_start_departure()
		game.filed_card += "\nRELEASE  %s  ·  J. Kowalski / T. Vang / Brandt" % game.clock()
		game.sync_survey_scene()
		game.speak("TOU","There’s my signature. Tell Kowalski she can keep the book. I’ll take Thirty-eight home.")
		game.rig.show_note("Release signed. File the slip at the green desk inside OFFICE / FAX.",6.)
	elif item == "angie":
		campaign.evidence["angie_consent"] = game.rig.odo
		game.job.angie_note = NOTES.angie_consent
		var met: bool = (game.slips + game.pending_slips).any(func(s): return s.get("vin","") == game.job.vin)
		var intro := "You pulled this one out for me once." if met else "Blue sedan’s mine."
		game.speak("ANGIE",intro + " Won’t start. My ride to Memorial needs the drive. Here, I signed it.")
		# Leave her on the porch for the signature, then turn as she tells the plow story.
		game.job.angie_return_time = -game.sub_time
		game.protected_sub = true
		game.queue_speech("ANGIE","Duane sat out there with the plow running. Those lights sat too. He lifted the blade and pulled out. They went right with him.",false,true,0.4,"angie_plow")
		game.sync_survey_scene()
	elif item == "angie_signed":
		game.show_message("BRANDT","N5420 · Signed storage order from Angie Kraemer. Lights moved when the plow pulled out.")

func advance_angie_return(dt: float) -> void:
	if not game.job.has("angie_return_time"): return
	game.job.angie_return_time += dt
	if game.job.angie_return_time >= ANGIE_DOOR_SHUT:
		game.job.erase("angie_return_time")
		game.sync_survey_scene()
		game.save()
	else:
		place_angie_return()

func place_angie_return() -> void:
	var house: Node3D = game.county.case_models.get("angie_house")
	if not house: return
	var door := house.get_node("FrontDoor") as Node3D
	var t := float(game.job.get("angie_return_time",-1.0))
	var opening := smoothstep(ANGIE_ENTER_AT-.9,ANGIE_ENTER_AT,t) * (1.0-smoothstep(ANGIE_INSIDE_AT,ANGIE_DOOR_SHUT,t))
	door.rotation.y = opening*deg_to_rad(85.)
	var site: Node3D = game.county.case_models.get("angie")
	if not site: return
	var angie := site.get_node("AngieKraemer") as Node3D
	var signing_spot: Vector3 = game.county.story_point("angie")
	var at_handle := door.position.z + .58
	var approach := clampf((t-.42)/1.35,0.,1.)
	var enter := clampf(inverse_lerp(ANGIE_ENTER_AT,ANGIE_INSIDE_AT,t),0.,1.)
	var z := lerpf(signing_spot.z,at_handle,approach)
	angie.position = Vector3(signing_spot.x,door.position.y,lerpf(z,door.position.z-1.50,enter))
	# From the handle she looks back toward Alder Cut as she recalls the plow.
	var glance := smoothstep(1.77,2.6,t)*(1.0-smoothstep(6.2,7.1,t))
	angie.rotation.y = (1.0-smoothstep(0.,.78,t))*PI*.5 + glance*PI*.48
	if (approach > 0. and approach < 1.) or (enter > 0. and enter < 1.):
		game.rig.Scene.walk_person(angie)
	else:
		var animation := angie.get_node("AnimationPlayer") as AnimationPlayer
		if animation.current_animation != "idle": animation.play("idle",.15)

func _tou_figure() -> Node3D:
	var site: Node3D = game.county.case_models.get("tou")
	return site.get_node_or_null("TouVang") if is_instance_valid(site) else null

func tou_position() -> Vector3:
	var figure := _tou_figure()
	return figure.global_position if is_instance_valid(figure) else game.county.story_point("tou_clearing")

func _offer_tou_ride() -> void:
	var tou := _tou_figure()
	var rig = game.rig
	if not is_instance_valid(tou) or game.job.has("tou_boarding"): return
	if rig.flat_distance(rig.get_truck_position(),tou.global_position) > TOU_BOARDING_RANGE or not rig.is_stopped():
		game.speak("TOU","Bring the cab up here, would you? There’s a seat in there I could use.")
		return
	var walk := PassengerWalk.new(tou,3)
	if not walk.plot(rig,rig.passenger_step()):
		rig.show_note("Leave room beside the passenger door and offer Tou the ride again.",5)
		return
	tou_walk = walk
	game.job.erase("tou_waiting")
	game.job.tou_boarding = walk.save_state(rig)
	game.speak("TOU","Coffee’s still warm. Been forty minutes, maybe. I’d like a ride to my truck.")

func restore_tou_boarding() -> void:
	tou_walk = null
	if game.mode != "fieldwork" or game.job.get("case_id") != "ride": return
	var tou := _tou_figure()
	if not is_instance_valid(tou): return
	var rig = game.rig
	if game.job.has("tou_boarding"):
		tou_walk = PassengerWalk.new(tou,3)
		tou_walk.restore(rig,game.job.tou_boarding)
		rig.Scene.walk_person(tou)
	else:
		tou.position = rig.unpack_point(game.job.get("tou_waiting"),game.county.story_point("tou_clearing"))
		tou.rotation.y = PI
		tou.get_node("AnimationPlayer").play("idle")

func advance_tou_boarding(dt: float) -> void:
	if not tou_walk: return
	var tou := tou_walk.person
	var rig = game.rig
	# A moving truck or rehearsal jump leaves Tou outside, where the operator can offer again.
	if not rig.is_stopped() or (not tou_walk.route.is_empty() and rig.flat_distance(tou_walk.route[-1],rig.passenger_step())>.75):
		game.job.tou_waiting = rig.pack_point(tou.position)
		game.job.erase("tou_boarding")
		tou_walk = null
		tou.get_node("AnimationPlayer").play("idle")
		rig.show_note("Tou is waiting. Park and offer him the passenger seat again.",5)
	elif tou_walk.advance(rig,dt):
		game.job.erase("tou_boarding")
		tou_walk = null
		campaign.evidence["passenger"] = rig.odo
		game.record_visit()
		game.mode = "return"
		game.sync_survey_scene()
		rig.sound_event.emit("door")
		rig.show_note("Tou is aboard. Take him to EVIDENCE HOLD at Brandt’s.",5)
		game.save()
	else:
		game.job.tou_boarding = tou_walk.save_state(rig)

func reset_tou_boarding() -> void:
	game.job.erase("tou_boarding")
	game.job.erase("tou_waiting")
	restore_tou_boarding()

func _start_departure() -> void:
	for car in game.physical_cars:
		if is_instance_valid(car) and car.get_meta("vin","") == game.county.Scene.UNIT_VIN:
			released_pickup = car
			break
	if not is_instance_valid(released_pickup):
		return
	game.physical_cars.erase(released_pickup)
	game.hold_door_open = false
	game.Rig.Scene.close_driver_door(released_pickup)
	game.held_pickup = null
	campaign.evidence["unit_departed"] = game.rig.odo
	game.county.Scene.car_lamps(released_pickup,"running",-1)
	# Nose out through the open bay. Round the office, pass through the
	# gate and turn north into the right-hand lane of County K.
	var points: Array[Vector3] = [released_pickup.position,Vector3(-35,0,-45),Vector3(-24,0,-54),
		Vector3(-12,0,-61),Vector3(-4,0,-63),Vector3(2,0,-69),Vector3(2,0,-88),Vector3(2,0,-275)]
	departure_path.clear_points()
	for i in points.size():
		var before := points[maxi(0,i-1)]
		var after := points[mini(points.size()-1,i+1)]
		var tangent := before.direction_to(after)
		departure_path.add_point(points[i],-tangent*points[i].distance_to(before)*.28,tangent*points[i].distance_to(after)*.28)
	departure_distance = 0.0
	departure_speed = 0.0

func advance_departure(dt: float) -> void:
	if not is_instance_valid(released_pickup):
		return
	var length := departure_path.get_baked_length()
	var nose := departure_path.sample_baked(minf(length,departure_distance+3.5))
	if game.rig.in_wrecker(nose) or (not game.rig.in_cab and nose.distance_to(game.rig.foot)<1.1):
		departure_speed = 0.0
		return
	departure_speed = move_toward(departure_speed,3.5 if departure_distance<42 else 10.0,dt*1.75)
	departure_distance = minf(length,departure_distance+dt*departure_speed)
	var at := departure_path.sample_baked(departure_distance)
	var ahead := departure_path.sample_baked(minf(length,departure_distance+.75))
	released_pickup.position = Vector3(at.x,game.county.ground_height(at.x,at.z),at.z)
	if departure_distance < length-.1:
		released_pickup.rotation.y = atan2(at.x-ahead.x,at.z-ahead.z)
	else:
		released_pickup.queue_free()
		released_pickup = null

func procedure() -> String:
	match game.job.get("case_id",""):
		"commission":
			if tower_height >= 0.0:
				return tower_instruction()
			if not campaign.has_tower_note():
				return "Find the ladder on the east leg of the Esker water tower. Climb to the tank."
		"bridge":
			if game.rig.phase == "scene":
				return "West on 64. Take the east bank past the dam to the landing. Keep the wrecker ashore and run the line onto the ice."
		"mail":
			if game.rig.phase == "scene":
				return "Recover the carrier’s wagon at the N5104 boxes. One set of boot prints leads into the field."
		"line":
			if not campaign.evidence.has("last_cap"):
				return "Pass N5420 on Alder Cut. Find Tou’s pencil at the striped stakes."
		"ride":
			if game.job.has("tou_boarding"):
				return "Keep the wrecker stopped while Tou walks to the passenger door."
			if game.mode == "fieldwork":
				var at := tou_position()
				if game.rig.flat_distance(game.rig.get_truck_position(),at) > TOU_BOARDING_RANGE:
					return "Take the wrecker past N5420 to the striped stakes. Park on Alder Cut beside Tou with the passenger door clear."
				if game.rig.in_cab:
					return "Stop beside Tou, step out and offer him the passenger seat."
				var use := "tap OFFER RIDE" if game.desk.is_touch_mode() else "press E"
				return "Walk up to Tou, face him and %s to offer him the passenger seat." % use
			if not campaign.released:
				return tou_release_instruction()
			return game._filing_directions(game._site_action())
		"angie":
			if not campaign.evidence.has("angie_consent"):
				return "At N5420 Alder Cut, get Angie’s signature at the porch before rigging."
	if ready_to_report():
		return "Back in the cab, radio your findings to Arlene."
	return ""

func notebook() -> Array:
	var rows := []
	for item: String in NOTES:
		var matched: bool = campaign.has_tower_note() if item == "hoffmann_field" else campaign.evidence.has(item)
		if matched:
			rows.append(NOTES[item])
			if item == "passenger":
				for question: int in campaign.asked:
					rows.append(Campaign.QUESTIONS[question][2])
	return rows
