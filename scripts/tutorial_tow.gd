extends RefCounted

const Dispatch := preload("res://scripts/dispatch.gd")
const Sites := preload("res://scripts/county_sites.gd")
const RoadDirections := preload("res://scripts/road_directions.gd")
const PICKUP := Vector3(39, 0, -7.2)
const VIN := "1BTRS39C5TJ002214"
const TITLE := "Tutorial tow"

static func matches(record: Dictionary) -> bool:
	# The same sedan is on the active ticket and its filed carbon in every save.
	return record.get("vin") == VIN

static func available(game) -> bool:
	return game.active and game.mode == "available" and game.rig.in_cab and not game.rig.rollback_active \
		and game.truck_in_yard() and not game.fuel_can.needed(game) and not game.fuel_can.en_route() \
		and not game.slips.any(matches)

static func awaiting_contract(game) -> bool:
	# The filed carbon keeps the final directions alive across Continue, until
	# another contract takes over. Older saves need no extra tutorial flag.
	return game.active and game.mode == "available" and game.job.is_empty() \
		and game.pending_slips.is_empty() and not game.slips.is_empty() and matches(game.slips.back())

static func ticket(number: int) -> Dictionary:
	return {
		"id":"tutorial_tow", "number":number, "kind":"hazard", "site":"coop", "route":"coop",
		"title":TITLE, "road":"Highway 64", "location":"Highway 64 · Esker Co-op",
		"point":PICKUP, "angle":PI/2, "variant":0, "vehicle":Dispatch.VEHICLES[0],
		"plate":"WIS 214", "vin":VIN, "untaped":true, "reply":"clear",
		"schedule":Dispatch.scheduled_miles(Vector2(PICKUP.x, 0)),
		"dispatch":"Blue sedan at Esker Co-op. Starter quit. Follow the cream dashes. Right out of the yard, then left at Main. I'll walk you through the hookup.",
		"directions":"Take County K south to Main. Turn left and look for the blue sedan by the co-op bins.",
		"haul_line":"Axle’s up and strapped. Come back to the yard, Brandt. Storage is on your right inside the gate."
	}

static func instruction(game, site: String, action: String, rig_hint: String) -> String:
	var rig = game.rig
	var touch: bool = game.desk.is_touch_mode()
	var use := "Tap USE" if touch else "Press E"
	var exit_cab := "Tap EXIT CAB" if touch else "Press E to step out"
	if awaiting_contract(game):
		if rig.in_cab:
			var next := "Tap RADIO, then Take contract" if touch else "Press R, then choose Take contract"
			return next + ("." if game.tow_guidance else " or Keep guide for this call.")
		if Sites.inside_office(rig.foot):
			return "Leave through the open OFFICE / FAX door and walk back to the truck for your next contract."
		var enter_cab := "Tap ENTER CAB" if touch else "Press E to climb in"
		if action == "enter":
			return "%s, then use the cab radio for your next contract." % enter_cab
		var toward_truck: Vector3 = rig.get_truck_position() - rig.foot
		return "Walk %s back to the truck. %s at a cab door." % [RoadDirections.cardinal(Vector2(toward_truck.x,toward_truck.z)),enter_cab]
	if game.mode in ["return","invoice"]:
		if site == "fax": return "%s to send the fax and finish the tutorial." % use
		var at: Vector3 = rig.get_player_position()
		if rig.in_cab and not game.county.inside_yard_gate(Vector2(at.x,at.z)):
			return game.route_cue if not game.route_cue.is_empty() else "Return to Brandt’s yard for the office fax."
		if not rig.in_cab and Sites.inside_office(at):
			return "Walk up to the green desk and face the cream fax machine."
		var offset := Vector2(Sites.OFFICE_DOOR.x-at.x,Sites.OFFICE_DOOR.z-at.z)
		if rig.in_cab:
			if offset.length() < 8.0:
				return "Stop by the lit OFFICE / FAX door. %s." % exit_cab
			return "Drive %s to the lit OFFICE / FAX door beside EVIDENCE HOLD." % RoadDirections.cardinal(offset)
		if offset.length() < 5.0:
			return "Go through the open OFFICE / FAX door. The fax is straight ahead on the green desk."
		return "Walk %s to the lit OFFICE / FAX door beside EVIDENCE HOLD." % RoadDirections.cardinal(offset)
	if game.mode == "haul":
		if rig.at_dropoff():
			if rig.in_cab:
				if not rig.is_stopped(): return "Brake between the amber lights at STORAGE."
				return "%s and walk to the left rear panel." % exit_cab
			return "%s at the left rear panel to lower the lift and release the sedan." % use
		if not rig.in_cab:
			return "Walk to a cab door and tap ENTER CAB." if touch else "Walk to a cab door and press E to climb in."
		return game.route_cue if not game.route_cue.is_empty() else "Tow the sedan to the amber lights at STORAGE in Brandt’s yard."
	if rig.in_cab:
		if not rig.near_casualty(rig.CABLE_REACH):
			if game.truck_in_yard() and rig.odo - game.dispatch_odo < .02:
				return "Hold GAS and steer with the wheel. Turn right out of the yard gate." if touch else "Use W to drive and A/D to steer. Turn right out of the yard gate."
			return game.route_cue if not game.route_cue.is_empty() else "Drive to Esker Co-op on Main. Look for the blue sedan."
		# The stripes are a suggested setup. Any clear, short pull from behind the truck works.
		var behind: Vector3 = rig.truck.to_local(rig.car.global_position)
		if behind.z < 7.0 or behind.z > 26.0 or absf(behind.x) > behind.z * .45:
			return "Park in the white stripes ahead of the sedan, with the truck’s hood toward County K."
		if not rig.is_stopped(): return "Hold %s to stop with the sedan behind you." % ("BRAKE" if touch else "Space")
		var destination := "sedan" if rig.phase == "scene" else "yellow WINCH panel"
		return "%s and walk to the %s." % [exit_cab,destination]
	match action:
		"turn_wrecker","other_bumper","stow_to_reposition": return rig.context_text()
		"flare": return "%s beside the sedan to set a road flare." % use
		"too_far": return "Get back in the cab and park closer. The cable needs to reach the sedan."
		"cable": return "%s at the yellow panel to chock the wheels and take the cable." % use
		"attach": return "%s to hook the tow eye under the bumper." % use
		"winch":
			if rig.slip_cooldown > 0.0: return rig_hint
			return "Hold %s to reel the sedan in. Let go if the needle reaches red." % ("WINCH" if touch else "Space")
		"lift": return "%s at the panel to raise the wheel-lift and strap the axle." % use
	if rig.phase == "scene":
		if game.truck_in_yard() and not rig.near_casualty(rig.CABLE_REACH):
			return "Get back in the cab and drive to Esker Co-op."
		return "Use the left pad to walk to the blue sedan." if touch else "Walk to the blue sedan with WASD."
	return rig_hint
