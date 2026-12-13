extends RefCounted
## The county stop, the search over Mai's forecourt and the all-clear.

const Scene := preload("res://scripts/rig_scene.gd")
const Kit := preload("res://scripts/rig_mesh.gd")
const FuelStore := preload("res://scripts/fuel_store.gd")
const SearchLights := preload("res://scripts/standstill_lights.gd")
const Shots := preload("res://scripts/standstill_camera.gd")

const OFFER_ACCEPT_LABEL := "Meet at Esker Fuel & Food"
const OFFER_DEFER_LABEL := "Keep me on rotation"

const BRIEF_1 := "Duane, tell Brandt what happened when you stopped on the cut."
const BRIEF_2 := "Had the motor running the whole time. Lights stayed where I stopped. Soon as I rolled, there they were in the wing mirror."
const BRIEF_3 := "That’s what Angie saw from her porch. Let’s try holding everybody where they are. Brandt, pull off at Fuel and Food. Face the parked cars."

const ASSEMBLE_1 := "Squads are parked. Mai’s got both cars off Main."
const ASSEMBLE_2 := "Blade’s down. I’ll hold the garage trucks."
const HOLD_INSTRUCTION := "That’s everybody. Brandt, stay parked. You can look around. Even if a car rolls, leave it. I’ll call you clear."
const NUDGE_1_LINE := "Front one rolled. Nobody in it."
const CORRECTION_LINE := "Park it again, Brandt. Stay in the cab. We’ve got time."
const RELEASE_ATTEMPT_LINE := "County units, go ahead for now. Call me when you’re back at Mai’s, Brandt."

const CLEAR_1 := "Wind’s back. God, it’s good to hear that. Duane, you all right?"
const CLEAR_2 := "Yeah. Just had to uncurl my fingers. I’ll go finish the church corner."
const CLEAR_3 := "Well, that’s off the board. Brandt, we’ve still got a lot of cars in the ditch. Radio me if you’re up for another tow."

const LOG_PARK := "Park at Fuel & Food facing the cars. Stay in the cab until Arlene calls."
const LOG_REPOSITION := "Leave both parking stalls clear. Park on the Fuel & Food forecourt so your cab faces the two parked cars."
const LOG_HOLD := "Stay parked in the cab. Look around if you like. Leave the cars where they are until Arlene calls you clear."

# Staging layout in the flat Esker Fuel & Food forecourt east of the diesel pumps,
# clear of Highway 64 (z=0), storefront entrance (-76.15,22.36), and pumps (-76.5..-65.5, 12.6..19.4).
const CAR1_BASE := Vector3(-60.5, 0.0, 19.8)
const CAR2_BASE := Vector3(-60.5, 0.0, 15.8)
const CAR_YAW := 1.65 # Facing west-southwest toward Esker Fuel & Food storefront.
const STRIPE_X := -62.55
const CARS_FOCUS := Vector3(-60.5, 0.7, 17.8)
const SQUAD_POS := Vector3(-68.0, 0.0, -9.2)
const PLOW_POS := Vector3(-42.0, 0.0, -8.8)
const PARKING := Vector3(-59,0,8.5)
const CAR_STALLS := Rect2(-65.65,14.45,7.65,6.85)

const NUDGE_1_TIME := 5.0
const NUDGE_1_ROLL := 2.30
const NUDGE_1_DUR := 2.15
const NUDGE_2_WAIT := 6.0 # ~11 seconds total from hold start.
const NUDGE_2_ROLL := 1.5
const NUDGE_2_SHIFT := 0.55
const NUDGE_2_DUR := 1.85
const FINAL_QUIET_TIME := 66.0
const RECHECK_DURATION := 6.0
const DEPART_DUR := 5.2

const DRIFT_SPEED_TOL := 0.14
const DRIFT_DIST_TOL := 0.20
const CAMERA_PHASES := ["hold_1","nudge_1","hold_2","nudge_2","final_quiet","departing"]

var phase := "" # "", "en_route", "assemble", "hold_intro", "hold_1", "nudge_1", "hold_2", "nudge_2", "final_quiet", "departing", "clearing", "credits", "complete"
var nudge_1_done := false
var nudge_2_done := false
var nudge_1_t := 0.0
var nudge_2_t := 0.0
var quiet_time := 0.0
var inspection_time := 0.0
var recheck_time := -1.0
var depart_t := 0.0
var correction_cooldown := 0.0
var corrected_this_break := false
var anchor_pos := Vector3.INF
var thawed_truck_at := Vector3.INF
var last_cue := ""
var restored_clearing := false
var _calm := 0.0
var _control_event := false
var _manual_view_left := 0.0
var filming := false

var props_root: Node3D
var car_1: Node3D
var car_2: Node3D
var car_1_wheels: Scene.RoadWheels
var car_2_wheels: Scene.RoadWheels
var squad_car: Node3D
var plow_truck: Node3D
var storefront_glow: SpotLight3D
var lights: SearchLights
var shot: Shots

func is_active() -> bool:
	return phase in ["en_route", "assemble", "hold_intro", "hold_1", "nudge_1", "hold_2", "nudge_2", "final_quiet", "departing", "clearing"]

func is_holding() -> bool:
	return phase in ["assemble", "hold_intro", "hold_1", "nudge_1", "hold_2", "nudge_2", "final_quiet", "departing", "clearing"]

func can_offer(game) -> bool:
	if game.campaign.stage < game.Campaign.ORDER.size():
		return false
	if game.sightings.is_departed() or is_active() or phase in ["credits", "complete"]:
		return false
	if game.mode != "available" or not game.job.is_empty():
		return false
	if game.fuel_can.en_route() or game.rig.loaded or game.rig.is_chocked():
		return false
	return true

func save_state() -> Dictionary:
	return {
		"phase": phase,
		"nudge_1_done": nudge_1_done,
		"nudge_2_done": nudge_2_done,
		"nudge_1_t": nudge_1_t,
		"nudge_2_t": nudge_2_t,
		"quiet_time": quiet_time,
		"inspection_time": inspection_time,
		"recheck_time": recheck_time,
		"lot_cooling": phase == "complete" and is_instance_valid(props_root),
		"depart_t": depart_t,
		"last_cue": last_cue,
		"anchor": [anchor_pos.x, anchor_pos.y, anchor_pos.z] if anchor_pos.is_finite() else [],
		"thawed_truck_at": [thawed_truck_at.x,thawed_truck_at.y,thawed_truck_at.z] if thawed_truck_at.is_finite() else [],
	}

func restore(data: Dictionary, game) -> void:
	clear_props(game)
	phase = str(data.get("phase", ""))
	nudge_1_done = bool(data.get("nudge_1_done", false))
	nudge_2_done = bool(data.get("nudge_2_done", false))
	nudge_1_t = float(data.get("nudge_1_t", 0.0))
	nudge_2_t = float(data.get("nudge_2_t", 0.0))
	quiet_time = float(data.get("quiet_time", 0.0))
	inspection_time = float(data.get("inspection_time", quiet_time if phase == "final_quiet" else 0.0))
	recheck_time = float(data.get("recheck_time",-1.0))
	if phase == "final_quiet" and not data.has("recheck_time") and inspection_time > quiet_time + .1:
		# Old saves restarted a separate minute-long timer after any touch.
		# Keep the shot and the ground thaw at their actual point in the sweep.
		quiet_time = minf(inspection_time,FINAL_QUIET_TIME)
	if phase in ["departing", "clearing", "credits", "complete"]:
		inspection_time = maxf(inspection_time,FINAL_QUIET_TIME)
	depart_t = float(data.get("depart_t", 0.0))
	last_cue = str(data.get("last_cue", ""))
	correction_cooldown = 0.0
	corrected_this_break = false
	var anc = data.get("anchor", [])
	if anc is Array and anc.size() == 3:
		anchor_pos = Vector3(float(anc[0]), float(anc[1]), float(anc[2]))
	else:
		anchor_pos = Vector3.INF
	var thaw: Array = data.get("thawed_truck_at",[])
	thawed_truck_at = Vector3(thaw[0],thaw[1],thaw[2]) if thaw.size() == 3 else Vector3.INF
	_calm = 0.0
	_control_event = false
	_manual_view_left = 0.0
	restored_clearing = false
	if game.sightings.is_departed() and phase == "clearing":
		# Saved between departure and Arlene's all-clear: rebuild cars and deliver clearance once, then quiet credits.
		restored_clearing = true
		ensure_props(game)
		_queue_clearance(game)
	elif is_active() or (phase == "credits" and game.sightings.credits_due):
		ensure_props(game)
		if phase == "assemble":
			_queue_assemble(game)
		elif phase == "hold_intro":
			_queue_hold_instruction(game)
	elif phase == "complete" and data.get("lot_cooling",false) and game.rig.get_truck_position().distance_to(FuelStore.FORECOURT) <= 150.0:
		ensure_props(game)
		finish_credits()
	if is_instance_valid(props_root):
		if phase in ["clearing","credits","complete"]:
			_search_lights(game).aftermath()
		_present(game)

func clear_props(game) -> void:
	_release_view(game)
	if is_instance_valid(props_root):
		props_root.hide()
		props_root.queue_free()
	props_root = null
	car_1 = null
	car_2 = null
	car_1_wheels = null
	car_2_wheels = null
	lights = null
	shot = null
	squad_car = null
	plow_truck = null
	storefront_glow = null

func ensure_props(game) -> void:
	if is_instance_valid(props_root):
		return
	props_root = Node3D.new()
	props_root.name = "StandstillStaging"
	game.world.add_child(props_root)
	# Crisp white parking stripes so the dark front tire crossing the line reads immediately.
	var marks := Kit.new(props_root)
	var stripe_y: float = game.county.ground_height(STRIPE_X, 17.8) + 0.042
	marks.box(Vector3(STRIPE_X, stripe_y, 17.8), Vector3(.18, .016, 8.8), Color("#eae7d9"))
	for div_z: float in [13.8, 17.8, 21.8]:
		marks.box(Vector3(STRIPE_X + 2.6, stripe_y, div_z), Vector3(5.2, .016, .16), Color("#eae7d9"))
	marks.finish()
	# Car 1 (closer car): dark sedan facing the storefront across the painted white stripe.
	car_1 = Scene.car(props_root, "unattended", 1, {"plate": "EKS 418", "vin": "1G1ND52J3TM418022", "untaped": true})
	car_1.name = "StandstillCar1"
	Scene.car_lamps(car_1, "running", -1)
	car_1_wheels = car_1.get_node_or_null("RoadWheels")
	storefront_glow = SpotLight3D.new()
	storefront_glow.position = Vector3(0.0, 0.72, -2.1)
	storefront_glow.light_color = Color("#ffebc2")
	storefront_glow.light_energy = 2.6
	storefront_glow.spot_range = 14.0
	storefront_glow.spot_angle = 48.0
	car_1.add_child(storefront_glow)
	# Car 2 (second car): silver/green sedan parked cleanly in the next stall.
	car_2 = Scene.car(props_root, "unattended", 2, {"plate": "TMR 209", "vin": "2G1WL52M9T9209114", "untaped": true})
	car_2.name = "StandstillCar2"
	car_2_wheels = car_2.get_node_or_null("RoadWheels")
	Scene.car_lamps(car_2, "running", -1)
	# Visibly stopped nearby county vehicles across Main Street.
	squad_car = Scene.car(props_root, "unattended", Scene.Squad.VARIANT, {"plate": "CO 14", "vin": "2FAFP71W4TX140014", "untaped": true})
	squad_car.name = "StandstillSquad"
	squad_car.position = Vector3(SQUAD_POS.x, game.county.ground_height(SQUAD_POS.x, SQUAD_POS.z), SQUAD_POS.z)
	squad_car.rotation.y = -1.35
	Scene.car_lamps(squad_car, "running", -1)
	plow_truck = Scene.county_plow(props_root)
	plow_truck.name = "StandstillPlow"
	plow_truck.position = Vector3(PLOW_POS.x, game.county.ground_height(PLOW_POS.x, PLOW_POS.z), PLOW_POS.z)
	plow_truck.rotation.y = PI * 0.5
	_apply_car_poses(game)

func _apply_car_poses(game) -> void:
	var nose := Vector3.FORWARD.rotated(Vector3.UP, CAR_YAW)
	var side := nose.cross(Vector3.UP)
	if is_instance_valid(car_1):
		var roll_dist := NUDGE_1_ROLL if nudge_1_done else smoothstep(0.0, 1.0, nudge_1_t) * NUDGE_1_ROLL
		var p1 := CAR1_BASE + nose * roll_dist
		p1.y = game.county.ground_height(p1.x, p1.z)
		car_1.position = p1
		car_1.rotation = Vector3(0.0, CAR_YAW, 0.0)
		if car_1_wheels:
			for hub: Node3D in car_1_wheels.hubs:
				hub.rotation.x = -roll_dist / maxf(0.2, car_1_wheels.radius)
	if is_instance_valid(car_2):
		var progress := 1.0 if nudge_2_done else nudge_2_t
		var roll_dist := smoothstep(0.0, .84, progress) * NUDGE_2_ROLL
		var p2 := CAR2_BASE + nose * roll_dist + side * smoothstep(.38,1.0,progress) * NUDGE_2_SHIFT
		p2.y = game.county.ground_height(p2.x, p2.z)
		car_2.position = p2
		car_2.rotation = Vector3(0.0, CAR_YAW, 0.0)
		if car_2_wheels:
			for hub: Node3D in car_2_wheels.hubs:
				hub.rotation.x = -roll_dist / car_2_wheels.radius

func accept_offer(game) -> bool:
	if not can_offer(game):
		return false
	phase = "en_route"
	quiet_time = 0.0
	inspection_time = 0.0
	recheck_time = -1.0
	thawed_truck_at = Vector3.INF
	_control_event = false
	_manual_view_left = 0.0
	anchor_pos = Vector3.INF
	correction_cooldown = 0.0
	corrected_this_break = false
	last_cue = "briefing"
	ensure_props(game)
	game.clear_speech_queue()
	game.sub_time = 0.0
	var road: String = game.sightings.once.get("matched_road","")
	var opening := BRIEF_1 if road.is_empty() else "Brandt, I pulled your report on %s. They stopped with you. Duane, tell him what you saw." % road
	game.queue_speech("DISPATCH", opening, true, true, 0.35, "standstill_brief_1")
	game.queue_speech("COUNTY PLOW", BRIEF_2, true, true, 0.35, "standstill_brief_2")
	game.queue_speech("DISPATCH", BRIEF_3, true, true, 0.35, "standstill_brief_3")
	game.save()
	return true

func defer_offer(game) -> void:
	if can_offer(game):
		game.speak("DISPATCH", "Copy, Brandt. I’ll keep you on rotation. Call me when you want to try Fuel and Food.", true)

func _queue_assemble(game) -> void:
	last_cue = "assemble"
	game.queue_speech("KOWALSKI", ASSEMBLE_1, true, true, 0.35, "standstill_asm_1")
	game.queue_speech("COUNTY PLOW", ASSEMBLE_2, true, true, 0.35, "standstill_asm_2")

func _queue_hold_instruction(game) -> void:
	last_cue = "hold_instruction"
	game.queue_speech("DISPATCH", HOLD_INSTRUCTION, true, true, 0.35, "standstill_hold_cue")

func _queue_clearance(game) -> void:
	last_cue = "clearance"
	game.queue_speech("DISPATCH", CLEAR_1, true, true, 0.35, "standstill_clear_1")
	game.queue_speech("COUNTY PLOW", CLEAR_2, true, true, 0.35, "standstill_clear_2")
	game.queue_speech("DISPATCH", CLEAR_3, true, true, 0.35, "standstill_clear_3")

static func _tag_pending(game, tag: String) -> bool:
	if game.current_speech_tag == tag and game.sub_time > 0.0:
		return true
	for item: Dictionary in game.speech_queue:
		if item.get("tag", "") == tag:
			return true
	return false

func in_staging_area(game) -> bool:
	var at: Vector3 = game.rig.get_truck_position()
	# Must be off Highway 64 in the Esker Fuel & Food forecourt, close enough to see both cars clearly.
	if at.z < 5.2 or at.z > 28.0 or at.x < -92.0 or at.x > -34.0:
		return false
	var dist := Vector2(at.x - CARS_FOCUS.x, at.z - CARS_FOCUS.z).length()
	return dist >= 5.5 and dist <= 29.0 and not game.rig.wrecker_overlaps(CAR_STALLS)

func facing_cars(game) -> bool:
	var at: Vector3 = game.rig.get_truck_position()
	var hood := Vector3.FORWARD.rotated(Vector3.UP, game.rig.heading)
	var to_cars := Vector3(CARS_FOCUS.x - at.x, 0.0, CARS_FOCUS.z - at.z)
	if to_cars.length_squared() < 0.01:
		return false
	return hood.dot(to_cars.normalized()) >= 0.32

func in_esker_lot(game) -> bool:
	var at: Vector3 = game.rig.get_truck_position()
	return Vector2(at.x - FuelStore.FORECOURT.x, at.z - FuelStore.FORECOURT.z).length() <= 46.0

func release_attempt(game, silent := false) -> void:
	if not is_active() or game.sightings.is_departed():
		return
	phase = ""
	quiet_time = 0.0
	anchor_pos = Vector3.INF
	corrected_this_break = false
	_calm = 0.0
	game.audio.set_sighting(0.0, 0.0)
	game.county.set_sighting_weather("", 0.0, 0.0)
	game.sightings.scene.set_story_lights(false)
	clear_props(game)
	if not silent:
		game.queue_speech("DISPATCH", RELEASE_ATTEMPT_LINE, true, true, 0.35, "standstill_release")
	game.save()

func _interrupted(game) -> bool:
	var rig = game.rig
	if not rig.in_cab:
		return true
	if absf(rig.speed) > DRIFT_SPEED_TOL:
		return true
	if anchor_pos.is_finite():
		var at: Vector3 = rig.get_truck_position()
		if Vector2(at.x - anchor_pos.x, at.z - anchor_pos.z).length() > DRIFT_DIST_TOL:
			return true
	return false

func _next_hold_phase() -> String:
	if not nudge_1_done:
		return "hold_1"
	if not nudge_2_done:
		return "hold_2"
	return "final_quiet"

func note_input() -> void:
	if phase in CAMERA_PHASES:
		_control_event = true

func _release_view(game) -> void:
	if is_instance_valid(shot): shot.release_view(game)
	filming = false

func _search_lights(game) -> SearchLights:
	if not lights:
		lights = SearchLights.new()
		props_root.add_child(lights)
		lights.stage(game,self)
	return lights

func _present(game) -> void:
	if phase in ["final_quiet","departing"]:
		game.sightings.scene.set_story_lights(false)
		_search_lights(game).present(game,self,inspection_time,depart_t if phase == "departing" else -1.0)
	if phase not in CAMERA_PHASES or _manual_view_left > 0.0 or not game.rig.in_cab or not game.rig.is_stopped():
		_release_view(game)
		return
	if not shot:
		shot = Shots.new()
		shot.name = "ForecourtCamera"
		shot.near = .08
		shot.far = 850.
		props_root.add_child(shot)
	var time := quiet_time
	match phase:
		"nudge_1": time = nudge_1_t * NUDGE_1_DUR
		"nudge_2": time = nudge_2_t * NUDGE_2_DUR
		"final_quiet": time = inspection_time
		"departing": time = depart_t
	shot.present(game,self,phase,time,lights)
	filming = true

## Evaluated AFTER rig.set_controls(...) in game._physics_process so vehicle motion is settled.
func advance(dt: float, game, playing: bool, using_controls := false) -> void:
	if phase == "complete":
		# Clean up staged ordinary cars once Brandt drives well away from Esker Fuel & Food.
		if is_instance_valid(props_root):
			var at: Vector3 = game.rig.get_truck_position()
			if at.distance_to(FuelStore.FORECOURT) > 150.0:
				clear_props(game)
		return
	if not is_active():
		return
	# Pause all timers cleanly during blocking UI, title, app suspension, or fuel delivery.
	if not playing:
		return
	if game.fuel_can.en_route() or game.rig.fuel <= 0.0:
		_release_view(game)
		return
	ensure_props(game)
	correction_cooldown = maxf(0.0, correction_cooldown - dt)
	var rig = game.rig
	var viewer: Vector3 = rig.get_player_position()
	var touched := _control_event or using_controls
	_control_event = false
	_manual_view_left = 1.5 if touched else maxf(0.0,_manual_view_left-dt)

	# If Brandt drives out of the Esker lot during an active hold (before departure), release county units.
	if phase in ["assemble", "hold_intro", "hold_1", "nudge_1", "hold_2", "nudge_2", "final_quiet"] and not in_esker_lot(game):
		release_attempt(game)
		return

	if phase in CAMERA_PHASES and phase != "departing":
		_calm = move_toward(_calm,1.0,dt*1.2)
		var interference := .18
		if phase == "final_quiet":
			# The receiver peaks as the visitors sweep the wrecker's cab.
			interference += .30 * smoothstep(47.,51.,inspection_time) * (1.-smoothstep(54.,58.,inspection_time))
		else:
			game.sightings.scene.set_story_lights(true,Vector3(-120.,16.,-64.),viewer,.85,.95,0.,true)
		game.audio.set_sighting(_calm,_calm*interference)
		game.county.set_sighting_weather("the_calm",_calm,.5)
	match phase:
		"en_route":
			# Arm once Brandt has actually parked in the staging area facing the cars, in the cab.
			if rig.in_cab and rig.is_stopped() and in_staging_area(game) and facing_cars(game):
				if not _tag_pending(game, "standstill_brief_3"):
					phase = "assemble"
					anchor_pos = rig.get_truck_position()
					_queue_assemble(game)
					game.save()
		"assemble":
			if not _tag_pending(game, "standstill_asm_1") and not _tag_pending(game, "standstill_asm_2") and game.sub_time <= 0.0:
				phase = "hold_intro"
				anchor_pos = rig.get_truck_position()
				_queue_hold_instruction(game)
				game.save()
		"hold_intro":
			_calm = move_toward(_calm, 1.0, dt * 0.7)
			game.audio.set_sighting(_calm, _calm * 0.18)
			game.county.set_sighting_weather("the_calm", _calm, 0.5)
			game.sightings.scene.set_story_lights(true, Vector3(-120.0, 16.0, -64.0), viewer, _calm * 0.85, 0.95, 0.0, true)
			# Begin counting qualified stillness ONLY once Arlene's instruction has been presented.
			if not _tag_pending(game, "standstill_hold_cue") and game.sub_time <= 0.0:
				phase = _next_hold_phase()
				quiet_time = 0.0
				anchor_pos = rig.get_truck_position()
				corrected_this_break = false
				game.save()
		"hold_1", "hold_2", "final_quiet":
			if _interrupted(game):
				if phase == "final_quiet":
					# One light breaks formation and waits at the cab. Repeated
					# movement holds the pass here instead of stacking penalties.
					if recheck_time < 0.: recheck_time = 0.
					if recheck_time < RECHECK_DURATION*.5:
						recheck_time = minf(RECHECK_DURATION*.5,recheck_time+dt)
				else:
					quiet_time = 0.0
				if not corrected_this_break and correction_cooldown <= 0.0:
					corrected_this_break = true
					correction_cooldown = 10.0
					game.queue_speech("DISPATCH", CORRECTION_LINE, true, true, 0.35, "standstill_correct")
				# Reset anchor when the driver regains a full stop back in the cab.
				if rig.in_cab and rig.is_stopped():
					anchor_pos = rig.get_truck_position()
				_manual_view_left = 1.5
				_present(game)
				return
			if not in_staging_area(game) or not facing_cars(game):
				if phase != "final_quiet": quiet_time = 0.0
				_manual_view_left = 1.5
				_present(game)
				return
			if not anchor_pos.is_finite():
				anchor_pos = rig.get_truck_position()
			corrected_this_break = false
			if phase == "final_quiet":
				if recheck_time >= 0.:
					recheck_time += dt
					if recheck_time >= RECHECK_DURATION: recheck_time = -1.
					_present(game)
					return
				inspection_time += dt
			quiet_time += dt
			if phase == "hold_1" and quiet_time >= NUDGE_1_TIME:
				phase = "nudge_1"
				nudge_1_t = 0.0
				quiet_time = 0.0
				game.save()
			elif phase == "hold_2" and quiet_time >= NUDGE_2_WAIT:
				phase = "nudge_2"
				nudge_2_t = 0.0
				quiet_time = 0.0
				game.save()
			elif phase == "final_quiet" and quiet_time >= FINAL_QUIET_TIME:
				phase = "departing"
				depart_t = 0.0
				game.save()
		"nudge_1":
			nudge_1_t = minf(1.0, nudge_1_t + dt / NUDGE_1_DUR)
			_apply_car_poses(game)
			if nudge_1_t >= 1.0:
				nudge_1_done = true
				phase = _next_hold_phase()
				quiet_time = 0.0
				if rig.in_cab and rig.is_stopped():
					anchor_pos = rig.get_truck_position()
				game.queue_speech("KOWALSKI", NUDGE_1_LINE, true, true, 0.35, "standstill_nudge_1")
				game.save()
		"nudge_2":
			nudge_2_t = minf(1.0, nudge_2_t + dt / NUDGE_2_DUR)
			_apply_car_poses(game)
			if nudge_2_t >= 1.0:
				nudge_2_done = true
				phase = "final_quiet"
				quiet_time = 0.0
				if rig.in_cab and rig.is_stopped():
					anchor_pos = rig.get_truck_position()
				game.save()
		"departing":
			depart_t = minf(DEPART_DUR, depart_t + dt)
			var slide := clampf(depart_t / 3.2, 0.0, 1.0)
			# Wind and snow return across the lot, followed by a quiet wipers beat.
			_calm = 1.0 - smoothstep(1.6, 3.6, depart_t)
			game.audio.set_sighting(_calm, 0.0)
			game.county.set_sighting_weather("the_calm" if _calm > 0.02 else "", _calm, slide)
			if depart_t >= DEPART_DUR:
				# Commit departure BEFORE releasing traffic or starting credits.
				game.sightings.once["story_departed"] = true
				game.sightings.clear_post_departure(game)
				phase = "clearing"
				_calm = 0.0
				game.audio.set_sighting(0.0, 0.0)
				game.county.set_sighting_weather("", 0.0, 0.0)
				game.sightings.scene.set_story_lights(false)
				_search_lights(game).aftermath()
				_queue_clearance(game)
				game.save()
		"clearing":
			if not _tag_pending(game, "standstill_clear_1") and not _tag_pending(game, "standstill_clear_2") and not _tag_pending(game, "standstill_clear_3") and game.sub_time <= 0.0:
				phase = "credits"
				game.sightings.credits_due = true
				game.save()
	_present(game)

func finish_credits() -> void:
	phase = "complete"
	if is_instance_valid(squad_car):
		squad_car.hide()
	if is_instance_valid(plow_truck):
		plow_truck.hide()

func hint_instruction(game) -> String:
	if not is_active():
		return ""
	if phase == "en_route":
		if in_esker_lot(game) and (not in_staging_area(game) or not facing_cars(game)):
			return LOG_REPOSITION
		return LOG_PARK
	if phase in CAMERA_PHASES and phase != "departing" and (not in_staging_area(game) or not facing_cars(game)):
		return LOG_REPOSITION
	return LOG_HOLD

func directions_note(game) -> Dictionary:
	if not is_active():
		return {}
	if phase == "en_route":
		var at: Vector3 = game.rig.get_truck_position()
		if in_esker_lot(game):
			return game._local_directions("Esker Fuel & Food   /   County standstill", LOG_REPOSITION if (not in_staging_area(game) or not facing_cars(game)) else LOG_PARK)
		return game._directions_to(Vector2(FuelStore.FORECOURT.x + 18.0, FuelStore.FORECOURT.z), "Esker Fuel & Food", "County standstill   /   Esker Fuel & Food", LOG_PARK)
	return game._local_directions("County standstill   /   Esker Fuel & Food", hint_instruction(game))
