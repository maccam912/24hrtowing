extends RefCounted
## The roads on Arlene's desk map, including the driveway through Brandt's gate.
## Positions are in the current county. Unprinted roads never enter the graph.

const Speech := preload("res://scripts/county_speech.gd")
const GATE := "Brandt yard"
const DRIVEWAY := Vector2(-28, -64)
const JUNCTION := Vector2(0, -64)
const START := 0
const FINISH := 1
const ORDINALS := ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]

var graph := AStar2D.new()
var sections: Array[Dictionary] = []
var junctions := {}

func build(roads: Array) -> void:
	graph.clear()
	sections.clear()
	junctions.clear()
	var streets: Array[Dictionary] = []
	for road: Dictionary in roads:
		var points: PackedVector2Array = road.points
		for i in range(1, points.size()):
			streets.append({"name":road.name, "a":points[i-1], "b":points[i]})
	streets.append({"name":GATE, "a":DRIVEWAY, "b":JUNCTION})
	var ids := {}
	for street in streets:
		var points := [street.a, street.b]
		for other in streets:
			var crossing = Geometry2D.segment_intersects_segment(street.a, street.b, other.a, other.b)
			if crossing != null:
				var point: Vector2 = crossing.snapped(Vector2.ONE * 0.01)
				if not points.has(point):
					points.append(point)
		var origin: Vector2 = street.a
		points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return origin.distance_squared_to(a) < origin.distance_squared_to(b))
		for i in points.size():
			var p: Vector2 = points[i]
			if not ids.has(p):
				ids[p] = ids.size() + 2
				graph.add_point(ids[p], p)
			if i > 0:
				var a: Vector2 = points[i-1]
				graph.connect_points(ids[a], ids[p])
				var section := {"name":street.name, "a":a, "b":p, "ids":[ids[a],ids[p]]}
				sections.append(section)
				for endpoint: Vector2 in [a, p]:
					if not junctions.has(endpoint):
						junctions[endpoint] = []
					junctions[endpoint].append(section)

func nearest_section(p: Vector2, forward := Vector2.ZERO) -> Dictionary:
	var best := INF
	var selected := {}
	for section in sections:
		var q := Geometry2D.get_closest_point_to_segment(p, section.a, section.b)
		var distance := p.distance_to(q)
		if section.name == GATE and distance > 6.0:
			continue
		var axis: Vector2 = (section.b - section.a).normalized()
		# Within the width of an intersection, prefer the road the truck faces.
		var score := distance + 3.0 * (1.0 - absf(forward.dot(axis)))
		if score < best:
			best = score
			selected = {"point":q, "section":section}
	return selected

func driven_road(p: Vector2) -> String:
	var nearest := nearest_section(p)
	if nearest.is_empty() or nearest.section.name == GATE or p.distance_to(nearest.point) >= 7.0:
		return ""
	return nearest.section.name

func route_points(start: Dictionary, end: Dictionary) -> PackedVector2Array:
	graph.add_point(START, start.point)
	graph.add_point(FINISH, end.point)
	for id: int in start.section.ids:
		graph.connect_points(START, id)
	for id: int in end.section.ids:
		graph.connect_points(FINISH, id)
	if start.section == end.section:
		graph.connect_points(START, FINISH)
	var path := graph.get_point_path(START, FINISH)
	graph.remove_point(START)
	graph.remove_point(FINISH)
	# When the origin is an intersection its temporary and permanent points coincide.
	var unique := PackedVector2Array()
	for point in path:
		if unique.is_empty() or unique[-1].distance_to(point) > 0.1:
			unique.append(point)
	return unique

static func cardinal(direction: Vector2) -> String:
	return ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"][posmod(roundi(rad_to_deg(atan2(direction.x, -direction.y)) / 45.0), 8)]

static func _turn(incoming: Vector2, outgoing: Vector2) -> String:
	return "right" if incoming.cross(outgoing) > 0 else "left"

func _street(a: Vector2, b: Vector2) -> String:
	return nearest_section((a+b) * 0.5, a.direction_to(b)).section.name

static func _cue(words: String, maneuver := "", next_instruction := "") -> Dictionary:
	return {"instruction":words, "maneuver":maneuver, "next_instruction":words if next_instruction.is_empty() else next_instruction}

# Count a crossing only on the sides where another named road actually branches.
# Brandt's private driveway has its own sign and isn't a numbered street turn.
func _count_exits(point: Vector2, incoming: Vector2, road: String, exits: Dictionary) -> void:
	var sides := {}
	for section: Dictionary in junctions.get(point, []):
		if section.name == road or section.name == GATE:
			continue
		var branch := point.direction_to(section.b if section.a == point else section.a)
		if absf(incoming.dot(branch)) < 0.95:
			sides[_turn(incoming, branch)] = true
	for side: String in sides:
		exits[side] += 1

static func _junction_turn(point: Vector2, road: String, next: String, incoming: Vector2, outgoing: Vector2, exits: Dictionary) -> String:
	if incoming.dot(outgoing) > 0.95:
		return "Continue straight onto %s." % next
	var side := _turn(incoming, outgoing)
	if next == GATE:
		return "Turn %s at the Brandt sign into the yard." % side
	if road == GATE:
		return "At the yard gate, turn %s onto %s and head %s." % [side, next, cardinal(outgoing)]
	var count: int = exits[side]
	var corner := " at the co-op" if point == Vector2.ZERO and next in ["Highway 64", "County K"] else ""
	if count < 1 or count > ORDINALS.size():
		return "Turn %s onto %s %s%s." % [side, next, cardinal(outgoing), corner]
	return "Take the %s %s onto %s %s%s." % [ORDINALS[count-1], side, next, cardinal(outgoing), corner]

static func _marker(shoulder: String, landmark: String) -> String:
	var side := " on the %s shoulder" % shoulder if not shoulder.is_empty() else ""
	var place := "" if landmark == "the pickup" else " by " + landmark
	return "Look for the red triangle%s%s." % [side, place]

static func _arrival(direction: Vector2, offset: Vector2, landmark: String, unmapped: bool, marked_pickup: bool) -> String:
	if unmapped:
		return "Watch the fire plates for %s beyond the edge of my plat." % landmark
	var lateral_distance := absf(direction.cross(offset))
	if marked_pickup:
		return _marker(_turn(direction, offset) if lateral_distance > 2.0 else "", landmark)
	if lateral_distance > 11.0:
		return "Look beyond the %s shoulder at %s." % [_turn(direction, offset), landmark]
	if lateral_distance > 2.0:
		return "Look on the %s shoulder at %s." % [_turn(direction, offset), landmark]
	return "Watch for %s." % landmark

func cue(position: Vector2, heading_degrees: float, destination: Vector2, landmark: String, unmapped := false, marked_pickup := false) -> Dictionary:
	if sections.is_empty():
		return {}
	# A slip can carry a fire number in parentheses after the place name.
	var place := landmark.get_slice(" (", 0)
	landmark = Speech.landmark(place) + landmark.substr(place.length())
	var forward := Vector2.UP.rotated(deg_to_rad(heading_degrees))
	var start := nearest_section(position, forward)
	var end := nearest_section(destination)
	var offset: Vector2 = destination - end.point
	var off_road := position.distance_to(start.point) > 10.0
	var to_stop := position.distance_to(destination)
	if to_stop <= 2.0 or (off_road and to_stop < 10.0):
		return _cue("You're at %s." % landmark)
	if unmapped and off_road and start.section.name == end.section.name:
		return _cue("That's off my sheet. Watch the fire plates for %s." % landmark)
	if off_road and to_stop < 45.0 and start.section.name == end.section.name:
		# Once across the shoulder on the destination side, the marker is behind us.
		var from_road: Vector2 = position - start.point
		if from_road.dot(offset) > 0.0:
			return _cue("Look %s for %s." % [cardinal(position.direction_to(destination)), landmark])
	var path := route_points(start, end)
	if path.is_empty():
		return _cue("I can't trace a road through to %s on my plat." % landmark)
	var rejoin := ""
	if off_road:
		rejoin = "Go %s to get back to the road at %s." % [cardinal(position.direction_to(start.point)), start.section.name]
		if path.size() == 1:
			var arrival := "Look %s for %s." % [cardinal(offset), landmark] if offset.length() > 2.0 else "Stop at %s." % landmark
			if marked_pickup:
				arrival = _marker(cardinal(offset), landmark)
			return _cue(rejoin + " " + arrival, "ahead", rejoin)
	if path.size() == 1 or (not off_road and start.section == end.section and start.point.distance_to(end.point) < 6.0):
		# Alongside the stop, the shoulder is relative to the truck as it faces now.
		return _cue(_arrival(forward, destination - position, landmark, unmapped, marked_pickup))

	var steps := PackedStringArray()
	var next_instruction := ""
	var maneuver := "ahead"
	var direction := path[0].direction_to(path[1])
	var street := _street(path[0], path[1])
	var travel := "Head %s on %s." % [cardinal(direction), street]
	if street == GATE:
		travel = "Pull into the yard at the Brandt sign." if end.section.name == GATE else "Pull up to the yard gate."
	if off_road:
		next_instruction = rejoin
		steps.append(rejoin)
		steps.append(travel)
	elif forward.dot(direction) < -0.62:
		maneuver = "around"
		next_instruction = "Turn around. " + travel
		steps.append(next_instruction)
	elif absf(forward.cross(direction)) > 0.72:
		maneuver = _turn(forward, direction)
		next_instruction = "Turn %s onto %s and head %s." % [maneuver, street, cardinal(direction)]
		if street == GATE:
			next_instruction = "Turn %s at the Brandt sign into the yard." % maneuver
		steps.append(next_instruction)
	elif street != GATE or end.section.name == GATE:
		steps.append(travel)

	var exits := {"left":0, "right":0}
	var distance := 0.0
	for i in range(1, path.size() - 1):
		distance += path[i-1].distance_to(path[i])
		var outgoing := path[i].direction_to(path[i+1])
		var next := _street(path[i], path[i+1])
		_count_exits(path[i], direction, street, exits)
		if next != street:
			var words := _junction_turn(path[i], street, next, direction, outgoing, exits)
			steps.append(words)
			if next_instruction.is_empty():
				next_instruction = words
				if distance < 75.0 and direction.dot(outgoing) <= 0.95:
					maneuver = _turn(direction, outgoing)
			exits = {"left":0, "right":0}
		direction = outgoing
		street = next
	if street != GATE or unmapped:
		steps.append(_arrival(direction, offset, landmark, unmapped, marked_pickup))
	return _cue(" ".join(steps), maneuver, next_instruction)
