extends RefCounted
## Each pose describes the wrecker's center and hood direction, including deliveries
## where the receiver checks the trailing vehicle or the rollback's lowered bed.
const Roof := preload("res://scripts/coop_roof.gd")
const Tutorial := preload("res://scripts/tutorial_tow.gd")
const Sites := preload("res://scripts/county_sites.gd")
const Routes := preload("res://scripts/guided_route.gd")
const TOW_KINDS := ["ditch", "hazard", "hold"]
const VISIT_KINDS := ["looksee", "field_visit"]

static func enabled(game) -> bool:
	if not game.active or not game.desk.started or game.finale.active or game.fuel_can.en_route() or game.rig.fuel <= 0.0:
		return false
	if Tutorial.matches(game.job) or game.job.get("guided",false) or (Tutorial.awaiting_contract(game) and not game.rig.in_cab):
		return true
	if not game.tow_guidance:
		return false
	if game.sightings.standstill.is_active():
		return game.sightings.standstill.phase == "en_route" or not game.rig.in_cab
	return not game.job.is_empty() or not game.survey.tracked_lead.is_empty() \
		or not game.pending_slips.is_empty() or game.west_orders.awaiting_handoff(game)

static func pose(point: Vector3, forward: Vector3, reverse_in := false) -> Dictionary:
	return {"point":Vector3(point.x,0,point.z), "forward":forward.slide(Vector3.UP).normalized(), "reverse_in":reverse_in}

static func destination(game) -> Dictionary:
	var rig = game.rig
	if game.mode == "fieldwork" and game.job.get("kind") in VISIT_KINDS:
		if game.job.get("kind") == "field_visit" and int(game.job.visit_step) >= 2:
			return {} # The findings are ready for the cab radio wherever the truck is parked.
		# Leave room to walk to the evidence, with the truck clear of the
		# porch, loading dock and closed boat ramp. These calls have no car.
		match str(game.job.get("id", "")):
			"n5104": return game.casework.stop_parking("house")
			"parish": return pose(Vector3(10,0,67),Vector3.BACK)
			"landing": return pose(Vector3(game.County.Flowage.ROAD_X,0,-149),Vector3.FORWARD)
			"dryhouse": return pose(Vector3(11,0,-212),Vector3.FORWARD)
		return {}
	if game.mode == "haul":
		return _delivery(rig)
	if game.casework.returning_tou():
		return pose(game.County.Bay.RELEASE_PARK,Vector3.LEFT)
	if (game.job.has("sheriff_order") and not game.west_orders.locked) or game.west_orders.awaiting_handoff(game):
		return pose(Vector3(-73,0,-64),Vector3.RIGHT)
	return office()

static func office() -> Dictionary:
	# Stop with the hood clear of the evidence shed post beside the office.
	return pose(Sites.OFFICE_DOOR + Vector3(3.,0.,-7.8), Vector3.LEFT)

static func _delivery(rig) -> Dictionary:
	var center: Vector3 = rig.dropoff.center
	if rig.tanker:
		return pose(center+Vector3.LEFT*10.,Vector3.LEFT)
	if rig.semi:
		var forward := Vector3.BACK if rig.job_site.z < center.z else Vector3.FORWARD
		return pose(center+forward*13.,forward)
	# Leave the car or the rollback's unloading footprint in the receiving bay.
	var trailing: float = rig.Rollback.DEPLOYED_Z + rig.Rollback.HALF_LENGTH + 2.64 if rig.rollback_active else 7.3
	if rig.vehicle_identity.has("sheriff_order") or rig.kind == "hold":
		return pose(center + Vector3.RIGHT*trailing,Vector3.RIGHT,true)
	if rig.axle_fault:
		return pose(center + Vector3.LEFT*trailing,Vector3.LEFT,true)
	if rig.rollback_active:
		return pose(center + Vector3.RIGHT*trailing,Vector3.RIGHT,true)
	return pose(center,Vector3.LEFT)

static func pickup(game) -> Dictionary:
	var rig = game.rig
	var site: Vector3 = rig.job_site
	var nose := Vector3.FORWARD.rotated(Vector3.UP,rig.job_yaw)
	if rig.kind == "passenger":
		# Stop alongside the rider, facing so the passenger door opens onto their shoulder.
		var rider: Vector3 = rig.get_witness_position()
		var road := _road_at(game,rider)
		var center := Vector3(road.point.x,0,road.point.y)
		var axis: Vector2 = road.section.a.direction_to(road.section.b)
		var hood := Vector3(axis.x,0,axis.y)
		if hood.cross(Vector3.UP).dot(rider-center) < 0.: hood = -hood
		return pose(center + hood.cross(Vector3.UP)*Routes.LANE_WIDTH_FROM_CENTER,hood)
	if Tutorial.matches(game.job) or rig.roof:
		var pocket := Roof.TRUCK_PAD.get_center()
		return pose(Vector3(pocket.x,0,pocket.y),Vector3.LEFT)
	if rig.flowage:
		var bank := Vector3(-512 if rig.flowage.west_salvage else rig.Flowage.ROAD_X-2.,0,site.z)
		return pose(bank,Vector3.LEFT if rig.flowage.west_salvage else Vector3.RIGHT,true)
	if rig.redirect:
		var gate: Dictionary = rig.redirect.site
		var at: Vector3 = rig.Redirect.point(gate,1.4,17.8)
		return pose(at,Vector3.FORWARD*float(gate.opening))
	if rig.berm:
		var low_end: Vector3 = rig.berm.patch.global_basis.z * -rig.berm.high_end
		if game.job.get("site") == "dairy":
			# The drive west of the barn leaves room to pull past its corner lamp.
			var lane := Vector3(78,0,424)
			return pose(lane,lane-site,true)
		# At Lindquist's, the west verge ends in trees. Leave room for the
		# forward staging bar and the hood before reversing onto the ridge.
		return pose(site+low_end*13.5,low_end,true)
	if game.job.get("site") == "fire_hall":
		return pose(site+Vector3.RIGHT*13.,Vector3.RIGHT,true)
	if rig._county_plow():
		return pose(site-nose*18.,-nose)
	if game.job.get("case_id") == "mail":
		# Back straight into the lane. The front eye can be pulled through the
		# opening, and the secured wagon follows the truck out facing Kolpack.
		return pose(Vector3(408,0,game.County.HOFFMANN_LANE_END.y),Vector3.LEFT,true)
	if rig.tree_recovery:
		return pose(site+Vector3.BACK*13.,Vector3.BACK,true)
	if rig.semi or rig.tanker:
		var road := _road_at(game,site)
		var ahead := site + nose*21.
		var center := Geometry2D.get_closest_point_to_segment(Vector2(ahead.x,ahead.z),road.section.a,road.section.b)
		var park := Vector3(center.x,0,center.y)
		return pose(park,park-site)
	var road := _road_at(game,site)
	var road_point := Vector3(road.point.x,0,road.point.y)
	if rig.roll_geometry:
		var axis: Vector3 = rig.roll_geometry.travel_axis(rig)
		if axis.dot(road_point-site) < 0.: axis = -axis
		return _roll_parking(game,site,axis)
	if rig.recovery_kind() == "level_field":
		var toward_road := site.direction_to(road_point)
		return pose(site+toward_road*18.,toward_road,true)
	# On a public road stage in the lane alongside the casualty. The lateral
	# offset and the 22 m lead put the winch behind the truck on a shallow pull.
	var along: Vector2 = road.section.a.direction_to(road.section.b)
	var side := Vector2(site.x,site.z)-Vector2(road.point)
	var arrival := _arrival_direction(game,road)
	if absf(arrival.dot(along)) > .35:
		if arrival.dot(along) < 0.: along = -along
	elif along.cross(side) < 0.:
		along = -along
	# Leave room to swing onto the river bridge between its guardrails.
	var lateral := side.limit_length(1.0 if game.job.get("site") == "bridge" else 3.5)
	var park2 := Vector2(road.point)+along*22.+lateral
	# Cross a junction on the same road, but avoid suggesting a position
	# beyond the end of a dead-end driveway or road closure.
	var continuation: Dictionary = game.current_road_map().nearest_section(park2,along)
	if continuation.section.name != road.section.name or park2.distance_to(continuation.point) > 7.:
		park2 = Vector2(road.point)-along*17.+lateral
	var at := Vector3(park2.x,0,park2.y)
	return pose(at,at-site)

static func _roll_parking(game, site: Vector3, roadward: Vector3) -> Dictionary:
	var rig = game.rig
	var side := Vector3(-roadward.z,0,roadward.x)
	var box := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = rig.bumper_query.collision_mask
	var best := {}
	var fewest_blocks := 100
	# A utility pole can stand between a clear shoulder and the overturned car.
	# Keep both drum leverage and a clear path for the body as it swings upright.
	for toward: float in [1.,-1.]:
		for offset: Vector2 in [Vector2(16,0),Vector2(19,-5),Vector2(19,5),Vector2(13,-4),Vector2(13,4),Vector2(15,-12),Vector2(15,12)]:
			var lead := roadward*toward*offset.x+side*offset.y
			var hood := lead.normalized()
			var rotation := Basis(Vector3.UP,atan2(-hood.x,-hood.z))
			var center := site+lead
			var blocks := 0
			# Sweep both bumpers from the stop bar back into the parking spot.
			var backing_distance := Routes.BACKING_DISTANCE
			box.size = Vector3(2.9,2.0,10.5+backing_distance)
			if _obstacle(rig,query,rotation,center+hood*(backing_distance*.5-.85)): blocks = 10
			var fairlead := center-hood*4.
			var span := site.distance_to(fairlead)
			box.size = Vector3(4.0,1.4,span/4.+.2)
			for i in 4:
				var at := site.lerp(fairlead,(i+.5)/4.)
				if _obstacle(rig,query,rotation,at): blocks += 1
			if blocks < fewest_blocks:
				# A clear pull inside a pasture can still be unreachable by truck.
				if Routes.path(game,center,hood,true).is_empty(): continue
				fewest_blocks = blocks
				best = pose(center,hood,true)
				if blocks == 0: return best
	return pose(site+roadward*16.,roadward,true) if best.is_empty() else best

static func _obstacle(rig, query: PhysicsShapeQueryParameters3D, rotation: Basis, at: Vector3) -> bool:
	at.y = rig.ground_height(at)+1.10
	query.transform = Transform3D(rotation,at)
	return not rig.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

static func route2_loose(game) -> Dictionary:
	var rig = game.rig
	if not is_instance_valid(rig.car):
		return {}
	var car_pos: Vector3 = rig.car.position
	var road := _road_at(game, car_pos)
	var road_pt := Vector3(road.point.x, 0.0, road.point.y)
	var along2: Vector2 = road.section.a.direction_to(road.section.b)
	var truck_pos: Vector3 = rig.get_truck_position()
	var along := Vector3(along2.x, 0.0, along2.y)
	if along.dot(truck_pos - car_pos) < 0.0:
		along = -along
	var park := road_pt + along * 11.5
	return pose(park, along)

static func _road_at(game, point: Vector3) -> Dictionary:
	return game.current_road_map().nearest_section(Vector2(point.x,point.z))

# Both bumpers can take a straight pull. Stage beyond the car in the direction
# the driver will arrive, including calls accepted away from Brandt's yard.
static func _arrival_direction(game, road: Dictionary) -> Vector2:
	var nav = game.current_road_map()
	var truck: Vector3 = game.rig.get_truck_position()
	var p := Vector2(truck.x,truck.z)
	var heading := Vector2.UP.rotated(-game.rig.heading)
	if p.distance_to(road.point) < 32.: return heading
	if game.county.inside_yard_gate(p): p = nav.DRIVEWAY
	var start: Dictionary = nav.nearest_section(p,heading)
	var path: PackedVector2Array = nav.route_points(start,road)
	if path.size() > 1: return path[-2].direction_to(path[-1])
	return p.direction_to(road.point)
