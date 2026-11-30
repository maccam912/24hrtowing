extends Sprite3D
## Open corners leave the fitting visible and take their color from the wrecker lettering.

func _ready() -> void:
	var art := Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var u := mini(x,31-x)
			var v := mini(y,31-y)
			if maxi(u,v) >= 11 or mini(u,v) >= 6: continue
			var face := u >= 1 and v >= 1 and maxi(u,v) < 10 and mini(u,v) < 4
			art.set_pixel(x,y,Color("#e8e0cb") if face else Color("#554536"))
	texture = ImageTexture.create_from_image(art)
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func refresh(game, enabled: bool) -> void:
	var target := target_for(game) if enabled and not game.rig.in_cab else Vector3.INF
	visible = target.is_finite()
	if not visible: return
	var toward_camera: Vector3 = game.rig.eyes.global_position - target
	# Lift the print just off the face of the hardware. Walls and the truck still occlude it.
	global_position = target + toward_camera.normalized() * minf(.12,toward_camera.length()*.1)
	# At arm's length keep the fitting framed, even on the game's low-resolution viewport.
	var depth := maxf(.04,-game.rig.eyes.to_local(global_position).z)
	pixel_size = minf(.06,minf(.005 + toward_camera.length()*.002,depth*.0032))

func screen_bounds(camera: Camera3D) -> Rect2:
	if not visible or not camera.is_position_in_frustum(global_position): return Rect2()
	var extent := pixel_size*16.0
	var corner := (camera.global_basis.x - camera.global_basis.y)*extent
	var dimensions := camera.get_viewport().get_visible_rect().size
	var start := camera.unproject_position(global_position-corner)/dimensions
	var end := camera.unproject_position(global_position+corner)/dimensions
	return Rect2(start,end-start)

func target_for(game) -> Vector3:
	var rig = game.rig
	if game.mode == "fieldwork" and game.job.get("case_id") == "ride":
		if game.job.has("tou_boarding"): return Vector3.INF
		var tou: Vector3 = game.casework.tou_position()
		return tou+Vector3.UP if rig.flat_distance(rig.get_truck_position(),tou) <= game.casework.TOU_BOARDING_RANGE else _door(rig)
	if game.casework.seeking_pencil():
		var stakes: Vector3 = game.county.story_point("last_cap")
		return stakes if rig.flat_distance(rig.foot,stakes) < 40. else _door(rig)
	if game.mode == "fieldwork" and game.job.get("case_id") == "line":
		return _door(rig)
	if game.TutorialTow.awaiting_contract(game):
		if game.County.Sites.inside_office(rig.foot):
			return game.County.Sites.OFFICE_DOOR + Vector3.UP*1.25
		return _door(rig)
	if game.mode in ["available","return","invoice"]:
		if game.casework.returning_tou():
			if not game.casework.tou_at_yard():
				return _door(rig)
			return game.county.bay_latch_point() if game.bay_locked else game.County.Bay.RELEASE_CARD
		if game.job.has("sheriff_order") and not game.west_orders.locked:
			return _door(rig) if rig.wrecker_overlaps(rig.WestBay.FLOOR.grow(.35)) else rig.WestBay.LATCH
		if game.job.get("kind") == "hold" and not game.bay_locked:
			return _door(rig) if rig.wrecker_overlaps(game.County.Bay.FLOOR) else game.county.bay_latch_point()
		if game.County.Sites.inside_office(rig.foot): return game.FAX + Vector3.UP*.2
		var office: Vector3 = game.County.Sites.OFFICE_DOOR
		return office + Vector3.UP*1.25 if rig.flat_distance(rig.foot,office) < 85. else _door(rig)
	if game.Route2Mail.active(game.job):
		var mail_stage: String = game.Route2Mail.stage_of(game.job)
		if mail_stage in ["detaching_roll", "lifting"]:
			return Vector3.INF
		if mail_stage == "intake_waiting":
			if is_instance_valid(game.route2.intake_wagon) and rig.flat_distance(rig.foot, game.route2.intake_wagon.global_position) < 85.0:
				return game.route2.intake_wagon.global_position + Vector3.UP * 1.05
			return _door(rig)
		if mail_stage == "waiting_approach" and is_instance_valid(rig.car):
			if rig.phase == "cable":
				return rig.car.global_position + Vector3.UP * 0.9
			return _panel(rig) if rig.flat_distance(rig.foot, rig.car.global_position) < 42.0 else _door(rig)
	if not is_instance_valid(rig.car): return Vector3.INF
	if rig.phase == "scene":
		if not rig.near_casualty(65.): return _door(rig)
		if game.job.has("sheriff_order") and not game.job.has("pickup_signature"):
			return rig.get_witness_position() + Vector3.UP*1.15
		if rig.kind == "hold":
			if not game.signed_card: return rig.get_witness_position() + Vector3.UP*1.15
			if not game.packed_tripod: return game.county.hold_tripod_point() + Vector3.UP*.84
		if game.job.get("case_id") == "angie" and not game.campaign.evidence.has("angie_consent"):
			return game.county.story_point("angie")
		if rig.boom_job() or rig.recovery_kind() == "ice": return _panel(rig)
		# The flare can be placed anywhere beside the casualty. Pick an open spot on the operator's side.
		var size: Vector3 = rig.car.get_meta("body_size")
		var side := -1. if rig.car.to_local(rig.foot).x < 0. else 1.
		var beside: Vector3 = rig.car.to_global(Vector3(side*(size.x+.60),0.,size.z*.35))
		beside.y = rig.ground_height(beside)+.30
		return beside
	if rig.ems_partner: return rig.ems_partner.global_position + Vector3.UP*1.15
	if rig.axle_fault and rig.phase in ["flared","cable","rigged","at_lift"]:
		var fault = rig.axle_fault
		if not fault.checked or (rig.rollback_active and not fault.skates) or (rig.phase == "at_lift" and rig.line_end != fault.end and not rig.dollies):
			return fault.wheel_position(rig)
	if rig.berm and not rig.berm.cleared and rig.phase in ["flared","cable","rigged"]:
		var point := _cribbing(rig)
		if point.is_finite(): return point
	if rig.rollback_active and rig.rollback_deck.hauls(rig):
		var deck = rig.rollback_deck
		if rig.phase == "at_lift":
			var to_work: int = deck.sides if deck.unloading else (3 ^ deck.sides)
			if to_work and deck.motion.is_empty():
				return _nearer(rig,to_work,deck.bed.to_global(Vector3(-1.36,.21,deck.CAR_CENTER)),deck.bed.to_global(Vector3(1.36,.21,deck.CAR_CENTER)))
			return _panel(rig)
		if not deck.motion.is_empty(): return _panel(rig)
	if rig.roof and rig.special_work < 1. and rig.phase in ["cable","rigged"]: return _roof(rig)
	if rig.rollover and rig.phase == "rigged" and rig.special_work >= 1. and not rig.rollover.check_cleared:
		return rig.side_eye(1.)
	if rig.redirect and (rig.phase == "cable" or rig.redirect.easing):
		var point: Vector3 = rig.redirect.marker(rig)
		return point if point.is_finite() else _panel(rig)
	match rig.phase:
		"flared":
			if rig.tanker and not rig.tanker.checked: return rig.tanker.to_global(rig.Tanker.CABINET)
			return _panel(rig) if rig.cable_setup_action() in ["cable","roof_setup","deck_out"] else _door(rig)
		"cable": return _hook(rig)
		"rigged","dollies": return _panel(rig)
		"at_lift":
			if rig.kind == "hold": return rig.car.to_global(Vector3(-1.05,.35,-rig.line_end*1.5))
			return _panel(rig)
		"loaded": return _panel(rig) if rig.at_dropoff() else _door(rig)
	return Vector3.INF

func _door(rig) -> Vector3:
	var handle: Vector3 = rig.Truck.DOOR_HANDLE
	if rig.truck.to_local(rig.foot).x < 0.: handle.x = -handle.x
	return rig.body.to_global(handle)

func _panel(rig) -> Vector3:
	if rig.rollback_active: return rig.panel_point()
	return rig.body.get_node("Hydraulics").to_global(Vector3(.08,.015,.105))

func _hook(rig) -> Vector3:
	if rig.semi:
		var point: Vector3 = rig.semi.marking(rig)
		return point if point.is_finite() else _panel(rig)
	if rig.tree_recovery and rig.special_work < 1.:
		return _panel(rig) if rig.tree_recovery.block_set else rig.tree_recovery.eye
	if rig.boom_job() and rig.special_work < 1.: return _panel(rig)
	if rig._roll_job() and rig.special_work < 1.:
		if rig.rollover and rig.second_line and not rig.rollover.fetched: return _panel(rig)
		return rig.side_eye(1. if rig.second_line else -1.)
	return _panel(rig) if rig.needs_winch_position() else rig.eyelet_point(rig.nearest_eyelet())

func _cribbing(rig) -> Vector3:
	var berm = rig.berm
	if not berm.inspected:
		return _nearer(rig,3,rig.car.to_global(Vector3(-.88,.38,0)),rig.car.to_global(Vector3(.88,.38,0)))
	# A pull toward the grounded axle can back straight off the ridge.
	if berm.pull_alignment(berm.pull_direction(rig)) < -.54: return Vector3.INF
	if not berm.collected: return berm.rack.global_position
	var remaining: int = 3 ^ berm.placed
	return _nearer(rig,remaining,berm.wheel_point(0),berm.wheel_point(1)) if remaining else Vector3.INF

func _roof(rig) -> Vector3:
	var roof = rig.roof
	var base: Vector3 = roof.ladder_base(rig)
	if roof.on_roof:
		if roof.slings == 3: return base + Vector3.UP*roof.TOP
		return _nearer(rig,3 ^ roof.slings,roof.pin(rig,-1.),roof.pin(rig,1.))
	if roof.ladder >= 0.: return base + Vector3.UP*(.55 if roof.slings == 3 else roof.TOP+.35)
	return _panel(rig) if roof.slings == 3 else base + Vector3.UP*1.35

# Left and right are independently secured on the bed, roof, and cribbing jobs.
func _nearer(rig, sides: int, left: Vector3, right: Vector3) -> Vector3:
	if sides == 1: return left
	if sides == 2: return right
	return left if rig.foot.distance_squared_to(left) < rig.foot.distance_squared_to(right) else right
