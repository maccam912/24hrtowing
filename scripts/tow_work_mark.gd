extends Sprite3D
## Open corners leave the fitting visible and take their color from the wrecker lettering.

var fitting_brackets: ImageTexture
var lettering_brackets: ImageTexture

func _ready() -> void:
	fitting_brackets = _brackets(32,32,11,6)
	lettering_brackets = _brackets(96,34,9,3)
	texture = fitting_brackets
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func _brackets(width: int, height: int, arm: int, stroke: int) -> ImageTexture:
	var art := Image.create_empty(width,height,false,Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			var u := mini(x,width-1-x)
			var v := mini(y,height-1-y)
			if maxi(u,v) >= arm or mini(u,v) >= stroke: continue
			var face := u >= 1 and v >= 1 and maxi(u,v) < arm-1 and mini(u,v) < ceili(stroke*.6)
			art.set_pixel(x,y,Color("#e8e0cb") if face else Color("#554536"))
	return ImageTexture.create_from_image(art)

func refresh(game, enabled: bool) -> void:
	var target := target_for(game) if enabled and not game.rig.in_cab else Vector3.INF
	visible = target.is_finite()
	if not visible: return
	var toward_camera: Vector3 = game.rig.eyes.global_position - target
	# Once the number is readable, frame both printed lines in the open door's plane.
	var label: Label3D = game.county.survey_door_label() if game.survey.tracked_lead == "unit" and toward_camera.length_squared() < 100. else null
	if label and target.is_equal_approx(label.global_position):
		var ink := label.get_aabb()
		texture = lettering_brackets
		billboard = BaseMaterial3D.BILLBOARD_DISABLED
		global_basis = label.global_basis
		global_position = label.to_global(ink.get_center() + Vector3.BACK*.015)
		# A restored Label3D can take a frame to build its glyph bounds.
		pixel_size = maxf(.011,maxf(ink.size.x/(texture.get_width()-10),ink.size.y/(texture.get_height()-10)))
		return
	texture = fitting_brackets
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	global_basis = Basis.IDENTITY
	# Lift the print just off the face of the hardware. Walls and the truck still occlude it.
	global_position = target + toward_camera.normalized() * minf(.12,toward_camera.length()*.1)
	# At arm's length keep the fitting framed, even on the game's low-resolution viewport.
	var depth := maxf(.04,-game.rig.eyes.to_local(global_position).z)
	pixel_size = minf(.06,minf(.005 + toward_camera.length()*.002,depth*.0032))

# A fitting behind the operator cannot be projected onto the windshield.
# Point around the nearer side of the truck, even when looking up or down.
func edge_direction(camera: Camera3D) -> Vector2:
	if not visible or camera.is_position_in_frustum(global_position): return Vector2.ZERO
	var at := camera.to_local(global_position)
	if at.z >= 0.0:
		return Vector2.LEFT if at.x < -.01 else Vector2.RIGHT
	return Vector2(at.x,-at.y).normalized()

func screen_bounds(camera: Camera3D) -> Rect2:
	if not visible or not camera.is_position_in_frustum(global_position): return Rect2()
	var dimensions := camera.get_viewport().get_visible_rect().size
	var axes := camera.global_basis if billboard == BaseMaterial3D.BILLBOARD_ENABLED else global_basis
	var half_width := axes.x*pixel_size*texture.get_width()*.5
	var half_height := axes.y*pixel_size*texture.get_height()*.5
	var bounds := Rect2(camera.unproject_position(global_position)/dimensions,Vector2.ZERO)
	for corner: Vector3 in [-half_width-half_height,-half_width+half_height,half_width-half_height,half_width+half_height]:
		bounds = bounds.expand(camera.unproject_position(global_position+corner)/dimensions)
	return bounds

func target_for(game) -> Vector3:
	var rig = game.rig
	if game.sightings.standstill.is_active(): return rig.cab_door_point()
	var case_stop: String = game.casework.guided_stop()
	if not case_stop.is_empty(): return game.casework.stop_target(case_stop)
	if game.mode == "fieldwork" and game.job.get("case_id") == "ride":
		if game.job.has("tou_boarding"): return Vector3.INF
		var tou: Vector3 = game.casework.tou_position()
		return tou+Vector3.UP if rig.flat_distance(rig.get_truck_position(),tou) <= game.casework.TOU_BOARDING_RANGE else rig.cab_door_point()
	if game.TutorialTow.awaiting_contract(game):
		if game.County.Sites.inside_office(rig.foot):
			return game.County.Sites.OFFICE_DOOR + Vector3.UP*1.25
		return rig.cab_door_point()
	if game.mode in ["available","return","invoice"]:
		if game.casework.returning_tou():
			if not game.casework.tou_at_yard():
				return rig.cab_door_point()
			return game.county.bay_latch_point() if game.bay_locked else game.County.Bay.RELEASE_CARD
		if game.west_orders.awaiting_handoff(game):
			var target: Vector3 = rig.WestBay.LATCH if game.west_orders.locked else rig.WestBay.COUNTERSIGN+Vector3.UP
			return target if rig.flat_distance(rig.foot,target) < 85. else rig.cab_door_point()
		if game.job.has("sheriff_order") and not game.west_orders.locked:
			return rig.cab_door_point() if rig.wrecker_overlaps(rig.WestBay.FLOOR.grow(.35)) else rig.WestBay.LATCH
		if game.job.get("kind") == "hold" and not game.bay_locked:
			return rig.cab_door_point() if rig.wrecker_overlaps(game.County.Bay.FLOOR) else game.county.bay_latch_point()
		if game.County.Sites.inside_office(rig.foot): return game.FAX + Vector3.UP*.2
		var office: Vector3 = game.County.Sites.OFFICE_DOOR
		return office + Vector3.UP*1.25 if rig.flat_distance(rig.foot,office) < 85. else rig.cab_door_point()
	if game.Route2Mail.active(game.job):
		var mail_stage: String = game.Route2Mail.stage_of(game.job)
		if mail_stage in ["detaching_roll", "lifting"]:
			return Vector3.INF
		if mail_stage == "intake_waiting":
			if is_instance_valid(game.route2.intake_wagon) and rig.flat_distance(rig.foot, game.route2.intake_wagon.global_position) < 85.0:
				return game.route2.intake_wagon.global_position + Vector3.UP * 1.05
			return rig.cab_door_point()
		if mail_stage == "waiting_approach" and is_instance_valid(rig.car):
			if rig.phase == "cable":
				return rig.car.global_position + Vector3.UP * 0.9
			return _panel(rig) if rig.flat_distance(rig.foot, rig.car.global_position) < 42.0 else rig.cab_door_point()
	if game.mode == "fieldwork" and game.job.get("kind") == "field_visit":
		var step := int(game.job.visit_step)
		if step >= 2: return rig.cab_door_point()
		var evidence: Vector3 = game.CountyVisits.point(game.county,game.job.id,step)
		return evidence if rig.flat_distance(rig.foot,evidence) < 85. else rig.cab_door_point()
	if not is_instance_valid(rig.car): return Vector3.INF
	if rig.kind == "passenger":
		if rig.phase == "scene":
			var rider: Vector3 = rig.get_witness_position()
			return rider+Vector3.UP if rig.get_truck_position().distance_to(rider) <= game.Rides.BOARDING_RANGE else rig.cab_door_point()
		if rig.phase == "passenger" and game.Rides.at_drop(game.job,rig.get_truck_position()):
			return rig.body.to_global(rig.Truck.DOOR_HANDLE)
		return rig.cab_door_point()
	if rig.phase == "scene":
		if not rig.near_casualty(65.): return rig.cab_door_point()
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
			return _panel(rig) if rig.cable_setup_action() in ["cable","roof_setup","deck_out"] else rig.cab_door_point()
		"cable": return _hook(rig)
		"rigged","dollies": return _panel(rig)
		"at_lift":
			if rig.kind == "hold": return rig.car.to_global(Vector3(-1.05,.35,-rig.line_end*1.5))
			return _panel(rig)
		"loaded": return _panel(rig) if rig.at_dropoff() else rig.cab_door_point()
	return Vector3.INF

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
