extends RefCounted
## A truck route in county XZ coordinates, shared by cab and chase guidance.
const Roads := preload("res://scripts/road_directions.gd")
const Fences := preload("res://scripts/fence_route.gd")
const County := preload("res://scripts/county.gd")
const Roof := preload("res://scripts/coop_roof.gd")
const LANE_WIDTH_FROM_CENTER := 2.05
const BACKING_DISTANCE := 9.0
const YARD_MOUTH := Vector2(-12, -64)
const WEST_GATE := Vector2(-61, -64)
# A truck already loaded on the north side of the boxes needs turning room
# for the trailing wagon. Circle the farmhouse and exit through the drive.
const MAIL_YARD_EXIT := [
	Vector2(429,310),Vector2(437,305),Vector2(449,306),Vector2(457,312),
	Vector2(462,321),Vector2(462,329),Vector2(457,336.5),Vector2(450,338),
	Vector2(438,337.5),Vector2(417,336)
]
# The co-op pocket faces west. The clear apron across Main has enough turning
# room to come back past the disabled car without driving into its bumper.
const COOP_TURN := [
	Vector2(53, 0), Vector2(68, 6), Vector2(77, 16), Vector2(72, 26),
	Vector2(60, 24), Vector2(50, 12), Vector2(41, -.6), Vector2(35, -5.25),
	Vector2(31.2, -6.9)
]

static func path(game, destination: Vector3, parking_forward := Vector3.ZERO, reverse_in := false) -> PackedVector2Array:
	var planned := _road_path(game,destination,parking_forward,reverse_in)
	return Fences.clear_path(game,planned,_round_corners)

static func _road_path(game, destination: Vector3, parking_forward: Vector3, reverse_in: bool) -> PackedVector2Array:
	var at: Vector3 = game.rig.get_truck_position()
	var start := Vector2(at.x, at.z)
	var facing := Vector2.UP.rotated(-game.rig.heading)
	var goal := Vector2(destination.x, destination.z)
	var hood := Vector2(parking_forward.x, parking_forward.z).normalized()
	var nav: Roads = game.current_road_map()
	var arrival := _approach(game, nav, start, goal, hood, reverse_in)
	var local := _remaining_approach(start, facing, arrival, reverse_in)
	if not local.is_empty():
		return _round_corners(local)
	if game.county.inside_yard_gate(start) and game.county.inside_yard_gate(goal):
		return _round_corners(_across_yard(start, facing, arrival, reverse_in))
	var departure := _departure(game.county, start)
	if game.rig.loaded and game.job.get("case_id") == "mail" and Rect2(419,299,51,42).has_point(start):
		var exit_lane := PackedVector2Array(MAIL_YARD_EXIT)
		var remaining := _remaining_approach(start,facing,exit_lane,false)
		if not remaining.is_empty():
			departure = remaining
		elif Rect2(420,311,18,18).has_point(start) and facing.y < -.45:
			departure.append_array(exit_lane)
	var source := nav.nearest_section(departure[-1], facing if departure.size() == 1 else Vector2.ZERO)
	var finish := nav.nearest_section(arrival[0])
	var centerline := nav.route_points(source, finish)
	if centerline.is_empty():
		return PackedVector2Array()
	var road := _in_lane(nav, centerline)
	# A truck already on a road should merge gently with the dots in its lane.
	if road.size() > 1:
		var separation := departure[-1].distance_to(road[0])
		if separation < 15.0:
			var merge := clampf(separation * 2.7, 5.0, 20.0)
			road[0] = road[0].move_toward(road[1], minf(merge, road[0].distance_to(road[1]) * .65))
	for p in road:
		_append(departure, p)
	for i in range(1, arrival.size()):
		_append(departure, arrival[i])
	_append(departure, goal)
	return _round_corners(departure)

static func _departure(county, start: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array([start])
	var yard_bounds: Rect2 = County.Sites.FENCED_YARD
	if county.west_lot_open:
		yard_bounds = yard_bounds.merge(County.Fittings.WEST_LOT)
	var behind_yard := Rect2(yard_bounds.position - Vector2(40,0), Vector2(40,yard_bounds.size.y))
	if county.inside_yard_gate(start):
		_leave_yard_stall(points, start)
		# The public map's driveway starts in the middle of the yard.
		_append(points, Vector2(clampf(start.x, Roads.DRIVEWAY.x, YARD_MOUTH.x), -64))
	elif behind_yard.has_point(start):
		# A truck outside the back of the enclosure cannot rejoin County K
		# along the nearest straight line. Go around the closer end, including
		# the extra stalls when the west lot has been purchased.
		var outside_z := yard_bounds.position.y - 9.0 if start.y < yard_bounds.get_center().y else yard_bounds.end.y + 9.0
		var verge_x := yard_bounds.position.x - 4.5
		_append(points, Vector2(verge_x, start.y))
		_append(points, Vector2(verge_x, outside_z))
		_append(points, Vector2(0, outside_z))
	elif county.alder_open and start.y < -470 and absf(start.x - County.CaseSites.ALDER_X) < 32:
		_append(points, Vector2(County.CaseSites.ALDER_X, -470))
	elif County.Memorial.LOT.has_point(start) and start.y > 13:
		_append(points, Vector2(834, 18))
		_append(points, Vector2(828, 0))
	elif County.East.LOT.has_point(start) and start.y > 13:
		_append(points, Vector2(1978, 19))
		_append(points, Vector2(1969, 0))
	return points

static func _approach(game, nav: Roads, start: Vector2, goal: Vector2, hood: Vector2, reverse_in: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	var roll := -hood if reverse_in else hood
	var lead := goal - roll * 6.0
	# A selected favor can take the operator away from an active recovery.
	var at_pickup: bool = game.mode == "fieldwork" and game.casework.guided_stop().is_empty()
	if Roof.TRUCK_PAD.has_point(goal) and hood.x < -.8:
		if start.x > 81.0 or (start.x > goal.x and start.y < 4 and Vector2.UP.rotated(-game.rig.heading).x < -.45):
			points = PackedVector2Array([Vector2(46, 0), Vector2(35, -5.25), Vector2(31.2, -6.9)])
		else:
			points = PackedVector2Array(COOP_TURN)
	elif game.county.inside_yard_gate(goal):
		points.append(YARD_MOUTH)
		if reverse_in and hood.x > .8:
			# Swing around in the open aisle before backing the load west.
			# The final approach passes through the middle of the west gate.
			var west: bool = County.Fittings.WEST_LOT.has_point(goal)
			var z := -64.0 if west else goal.y
			points.append_array(PackedVector2Array([Vector2(-31, -68.5), Vector2(-45, -71),
					Vector2(-53, -67), Vector2(-55, -60), Vector2(-51, -54),
					Vector2(-42, -53), Vector2(-32, z), Vector2(-23, z)]))
			if west:
				points.append(Vector2(-61, -64))
		elif County.Fittings.WEST_LOT.has_point(goal):
			points.append(Vector2(-61, -64))
		elif goal.y < -68:
			points.append(Vector2(-20, -67))
			points.append(Vector2(-28, goal.y))
		else:
			points.append(Vector2(-24, goal.y))
	elif at_pickup and game.rig.flowage and goal.y < -108 and goal.x < -415:
		if game.rig.flowage.west_salvage:
			# The west side of a legacy pull can be reached from the west end
			# of the highway bridge, without sending the wrecker over the ice.
			points.append_array(PackedVector2Array([Vector2(-520, 0), Vector2(-514, -12),
					Vector2(-514, goal.y + 14), Vector2(-517, goal.y + 5), Vector2(-525, goal.y)]))
		else:
			var road_x := County.Flowage.ROAD_X
			points.append_array(PackedVector2Array([Vector2(road_x, goal.y + 15),
					Vector2(road_x, goal.y + 9), Vector2(road_x + 3, goal.y + 3),
					Vector2(road_x + 10, goal.y)]))
	elif at_pickup and game.job.get("case_id") == "mail" and reverse_in:
		var lane_z := County.HOFFMANN_LANE_END.y
		var side := -1. if start.y < lane_z else 1.
		points.append_array(PackedVector2Array([Vector2(400,lane_z+side*40.),
				Vector2(405,lane_z+side*30.), Vector2(408,lane_z+side*21.),
				Vector2(408,lane_z+side*12.), Vector2(406.5,lane_z+side*6.),
				Vector2(402,lane_z+side*1.6), Vector2(397,lane_z),Vector2(393,lane_z)]))
	elif at_pickup and game.job.get("site") == "fire_hall":
		# Stay on the road side of the casualty until clear of the tanker bay.
		points.append_array(PackedVector2Array([Vector2(96, 0), Vector2(105, 6.4),
				Vector2(114, 15), Vector2(121, goal.y), lead]))
	elif at_pickup and game.rig.semi and (start.y - goal.y) * hood.y > -18.:
		# Both folded tractors face back toward River Lanes. Sweep out on the
		# open east turnout before lining the rear drum up in front of the cab.
		var s := signf(hood.y)
		var road_x := goal.x
		for delta: Vector2 in [Vector2(0, 24), Vector2(3, 13), Vector2(11, 7),
				Vector2(17, 0), Vector2(17, -9), Vector2(11, -14), Vector2(4, -12)]:
			points.append(Vector2(road_x + delta.x, goal.y + s * delta.y))
	elif game.sightings.standstill.phase == "en_route":
		# Turn in from Main on the road side of the cars, clear of their stalls and the pumps.
		var side := -1. if start.x < goal.x else 1.
		var lane := LANE_WIDTH_FROM_CENTER * -side
		var radius := goal.y - lane
		points.append(Vector2(goal.x + side * (radius + 6.),0.))
		for angle: float in [0.,PI/8,PI/4,3*PI/8,PI/2]:
			points.append(goal + Vector2(side*radius*(1.-sin(angle)),-radius*cos(angle)))
		return points
	elif County.RiverLanes.BAY.has_point(goal):
		var north_entry := hood.y > 0
		points.append_array(PackedVector2Array([Vector2(-608, -12 if north_entry else 114),
				Vector2(-599, 17 if north_entry else 92), Vector2(-596, 33 if north_entry else 73)]))
	elif County.Dairy.APRON.has_point(goal):
		var east := hood.x < 0
		points.append_array(PackedVector2Array([Vector2(141 if east else 94, 400),
				Vector2(137 if east else 96, 407), Vector2(130 if east else 102, goal.y)]))
	elif County.Memorial.DROP.has_point(goal):
		var east := hood.x < 0 or (hood == Vector2.ZERO and start.x > goal.x)
		points.append_array(PackedVector2Array([Vector2(876 if east else 828, 0),
				Vector2(873 if east else 833, 14), Vector2(866 if east else 842, goal.y)]))
	elif County.East.DROP.has_point(goal):
		# Highway Garage's long snow berm leaves an entry at each end.
		var east := hood.x < 0
		points.append_array(PackedVector2Array([Vector2(2042 if east else 1969, 0),
				Vector2(2043 if east else 1974, 14), Vector2(2037 if east else 1984, goal.y)]))
		if reverse_in:
			points.append(goal + hood * 14.0)
	elif game.county.alder_open and goal.y < -470 and absf(goal.x - County.CaseSites.ALDER_X) < 32:
		points.append(Vector2(County.CaseSites.ALDER_X, -470))
		_append(points, Vector2(County.CaseSites.ALDER_X, lead.y))
	elif reverse_in and not hood.is_zero_approx():
		# Approach the staging bar facing forward, then back along that same
		# heading. This leaves the winch aimed at the casualty when stopped.
		var line_up := goal - hood * 3.
		var snap := nav.nearest_section(line_up)
		var axis: Vector2 = snap.section.a.direction_to(snap.section.b)
		if axis.dot(start.direction_to(goal)) < 0.:
			axis = -axis
		var entry: Vector2 = snap.point - axis * 10.
		points.append(Geometry2D.get_closest_point_to_segment(entry, snap.section.a, snap.section.b))
		_append(points, line_up)
		_append(points, goal + hood * BACKING_DISTANCE)
	else:
		# Stay on the road abreast of the casualty before crossing the shoulder.
		# The last few metres give the operator the requested bumper/drum angle.
		var snap := nav.nearest_section(lead)
		var axis: Vector2 = snap.section.a.direction_to(snap.section.b)
		var entry: Vector2 = snap.point - axis * roll.dot(axis) * 4.0
		points.append(Geometry2D.get_closest_point_to_segment(entry, snap.section.a, snap.section.b))
	if points[-1].distance_to(lead) > .4 and not hood.is_zero_approx():
		_append(points, lead)
	_append(points, goal)
	return points

# Switch stalls around the central aisle without making an excursion to County K.
static func _across_yard(start: Vector2, facing: Vector2, arrival: PackedVector2Array, reverse_in: bool) -> PackedVector2Array:
	var result := PackedVector2Array([start])
	var goal := arrival[-1]
	_leave_yard_stall(result, start)
	if not reverse_in and goal.y > -56 and start.y < -69 and facing.x < -.35:
		# Pull away from STORAGE and sweep left, then turn back toward the office.
		for p: Vector2 in [Vector2(-49, -74), Vector2(-51, -68), Vector2(-47, -64),
				Vector2(-38, -65), Vector2(-30, -66), Vector2(-24, -63),
				Vector2(-22, -58), Vector2(-25, -52), Vector2(-32, goal.y)]:
			_append(result, p)
	else:
		if reverse_in:
			_append(result, Vector2(-25, -64))
		for i in range(1, arrival.size() - 1):
			_append(result, arrival[i])
	_append(result, goal)
	return result

# Enter the aisle before steering diagonally across the yard. In west
# storage the hold bay has two solid side fences, with its gate to the east.
static func _leave_yard_stall(points: PackedVector2Array, start: Vector2) -> void:
	if County.Fittings.WEST_LOT.has_point(start):
		if start.x < -74.0 and absf(start.y - WEST_GATE.y) > 4.5:
			_append(points, Vector2(-74, start.y))
		_append(points, Vector2(points[-1].x, WEST_GATE.y))
		_append(points, WEST_GATE)
	elif start.x < -42.0 and start.y > -50.8:
		# Leave EVIDENCE HOLD through the open east side of the shed.
		_append(points, Vector2(-24, start.y))

# Recover the current leg after a missed turn, cab change or mid-route save.
# Compare headings where the turnaround or a reversing lane crosses itself.
static func _remaining_approach(start: Vector2, facing: Vector2, points: PackedVector2Array, reverse_in: bool) -> PackedVector2Array:
	var best := INF
	var step := -1
	var backing_from := points.size()
	if reverse_in and points.size() >= 2:
		var backing := points[-2].direction_to(points[-1])
		for i in range(points.size() - 1, 0, -1):
			if points[i - 1].direction_to(points[i]).dot(backing) < .8:
				break
			backing_from = i
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var direction := a.direction_to(b)
		var alignment := facing.dot(direction)
		if i >= backing_from:
			alignment = -alignment
		var q := Geometry2D.get_closest_point_to_segment(start, a, b)
		var d := start.distance_to(q)
		if alignment < -.15 or d > 5.0:
			continue
		var score := d + (1.0 - alignment) * 2.0
		if score < best:
			best = score
			step = i
	var path_left := PackedVector2Array()
	if step >= 0:
		path_left.append(start)
		for i in range(step, points.size()):
			_append(path_left, points[i])
	return path_left

static func _append(points: PackedVector2Array, point: Vector2) -> void:
	if points.is_empty() or points[-1].distance_squared_to(point) > .04:
		points.append(point)

static func _in_lane(nav: Roads, points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var offsets := PackedVector2Array()
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var dir := a.direction_to(b)
		var name: String = nav.nearest_section((a + b) * .5, dir).section.name
		var width := LANE_WIDTH_FROM_CENTER
		if name in [Roads.GATE, "Alder Cut Rd", "Hoffmann lane", "River Rd"]:
			width = .55
		offsets.append(Vector2(-dir.y, dir.x) * width)
	for i in points.size():
		var offset := Vector2.ZERO
		if i > 0:
			offset = offsets[i - 1]
		if i < offsets.size():
			if i == 0 or offset.dot(offsets[i]) > .1:
				offset = offsets[i]
			else:
				offset += offsets[i]
		result.append(points[i] + offset)
	return result

static func _round_corners(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var result := PackedVector2Array([points[0]])
	for i in range(1, points.size() - 1):
		var p := points[i]
		var before := points[i - 1]
		var after := points[i + 1]
		var dot := before.direction_to(p).dot(p.direction_to(after))
		if dot > .98 or dot < -.70:
			# A reversal has to reach its staging point before backing up.
			_append(result, p)
			continue
		var radius := minf(7.0, minf(p.distance_to(before), p.distance_to(after)) * .42)
		var a := p.move_toward(before, radius)
		var b := p.move_toward(after, radius)
		_append(result, a)
		for t: float in [.25, .5, .75, 1.0]:
			_append(result, a.lerp(p, t).lerp(p.lerp(b, t), t))
	_append(result, points[-1])
	return result
