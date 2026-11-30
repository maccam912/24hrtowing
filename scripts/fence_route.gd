extends RefCounted
## The public roads and authored parking manoeuvres supply the normal route.
## Only a leg that clips a built fence needs a local detour.
const HALF_WIDTH := 1.55
const WORKING_ROOM := 8.0

static func clear_path(game, path: PackedVector2Array, round_corners: Callable) -> PackedVector2Array:
	var fences: Array = game.county.guide_fences()
	var overhang := 6.45 if game.rig.rollback_active else 4.25
	var result := PackedVector2Array()
	var i := 0
	while i < path.size():
		if result.is_empty() or _clear(result[-1],path[i],fences,overhang):
			result.append(path[i])
		else:
			# A rounded road join may put several intermediate samples right on
			# the wire. Resume on the clear stretch beyond those samples.
			while i+1 < path.size() and not _clear(path[i],path[i+1],fences,overhang):
				i += 1
			var bypass := _detour(game,result[-1],path[i],fences,overhang)
			if bypass.is_empty():
				return PackedVector2Array()
			if bypass.size() == 2:
				result.append(path[i])
				i += 1
				continue
			# Rejoin the road by the opening. A detour around a long fence can
			# pass our own lane well before the original road projection.
			var before := result.duplicate()
			before.reverse()
			before = _join_near_opening(game,before,bypass[1],fences,overhang)
			before.reverse()
			var after := _join_near_opening(game,path.slice(i),bypass[-2],fences,overhang)
			result = before
			bypass[0] = result[-1]
			bypass[-1] = after[0]
			var curved: PackedVector2Array = round_corners.call(bypass)
			var safe := true
			for leg in range(1,curved.size()):
				if not _clear(curved[leg-1],curved[leg],fences,overhang) or not _fixtures_clear(game,curved[leg-1],curved[leg],overhang):
					safe = false
					break
			result.append_array(curved.slice(1) if safe else bypass.slice(1))
			path = after
			i = 0
		i += 1
	return result

static func _join_near_opening(game, road: PackedVector2Array, opening: Vector2, fences: Array,
		overhang: float) -> PackedVector2Array:
	var travelled := 0.
	var best := 10.
	var join := Vector2.ZERO
	var resume := -1
	for i in range(1,road.size()):
		var a := road[i-1]
		var b := road[i]
		var axis := a.direction_to(b)
		if travelled > 200. or (i>1 and road[i-2].direction_to(a).dot(axis)<-.7): break
		var at := Geometry2D.get_closest_point_to_segment(opening,a,b)
		var offset := at.distance_to(opening)
		if offset < 15.:
			# Angle onto the lane over a truck length.
			at = at.move_toward(b,8.)
			var saving := road[0].distance_to(opening)+travelled+a.distance_to(at)-at.distance_to(opening)
			if saving > best and _clear(opening,at,fences,overhang) and _fixtures_clear(game,opening,at,overhang):
				best = saving
				join = at
				resume = i
		travelled += a.distance_to(b)
	if resume < 0: return road
	var adjusted := PackedVector2Array([join])
	if join.is_equal_approx(road[resume]): resume += 1
	adjusted.append_array(road.slice(resume))
	return adjusted

# Sweep a truck-width corridor past the endpoints to include both bumpers.
static func _clear(a: Vector2, b: Vector2, fences: Array, overhang: float) -> bool:
	var buffer := a.direction_to(b)*overhang
	var from := a-buffer
	var to := b+buffer
	var bounds := Rect2(from,Vector2.ZERO).expand(to).grow(HALF_WIDTH)
	for fence: Vector4 in fences:
		var p := Vector2(fence.x,fence.y)
		var q := Vector2(fence.z,fence.w)
		if not bounds.intersects(Rect2(p,Vector2.ZERO).expand(q),true):
			continue
		var nearest := Geometry2D.get_closest_points_between_segments(from,to,p,q)
		if nearest[0].distance_squared_to(nearest[1]) <= HALF_WIDTH*HALF_WIDTH:
			return false
	return true

static func _detour(game, a: Vector2, b: Vector2, fences: Array, overhang: float) -> PackedVector2Array:
	var graph := AStar2D.new()
	graph.add_point(0,a)
	graph.add_point(1,b)
	# Sample both sides of the ends of nearby fences. Connected fence runs
	# share corners, and the space between two separate runs is a real gate.
	var candidates := PackedVector2Array()
	var room := WORKING_ROOM if not game.rig.loaded else 11.0
	for fence: Vector4 in fences:
		var p := Vector2(fence.x,fence.y)
		var q := Vector2(fence.z,fence.w)
		var closest := Geometry2D.get_closest_points_between_segments(a,b,p,q)
		if closest[0].distance_to(closest[1]) > 45.0: continue
		var along := p.direction_to(q)
		var side := along.orthogonal()
		for end: Vector2 in [p,q]:
			for sign_x: float in [-1.,1.]:
				for sign_y: float in [-1.,1.]:
					var at := end+(along*sign_x+side*sign_y)*room
					if not candidates.has(at): candidates.append(at)
	for point in candidates:
		graph.add_point(graph.get_point_count(),point)
	for i in graph.get_point_count():
		for j in range(i+1,graph.get_point_count()):
			var from := graph.get_point_position(i)
			var to := graph.get_point_position(j)
			if _clear(from,to,fences,overhang):
				graph.connect_points(i,j)

	# Fence ends can also have a utility pole or a tree. Check candidate
	# detours against the county's solid fixtures before painting the line.
	while true:
		var ids := graph.get_id_path(0,1)
		if ids.is_empty(): break
		var clear := true
		for i in range(1,ids.size()):
			var from := graph.get_point_position(ids[i-1])
			var to := graph.get_point_position(ids[i])
			if not _fixtures_clear(game,from,to,overhang):
				graph.disconnect_points(ids[i-1],ids[i])
				clear = false
				break
		if clear: return graph.get_point_path(0,1)
	return PackedVector2Array()

static func _fixtures_clear(game, a: Vector2, b: Vector2, overhang: float) -> bool:
	var box := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = game.rig.bumper_query.collision_mask
	var space: PhysicsDirectSpaceState3D = game.rig.get_world_3d().direct_space_state
	var steps := maxi(1,ceili(a.distance_to(b)/6.))
	var direction := a.direction_to(b)
	var basis := Basis(Vector3.UP,atan2(-direction.x,-direction.y))
	box.size = Vector3(2.*HALF_WIDTH,1.7,a.distance_to(b)/steps+2.*overhang)
	for i in steps:
		var at := a.lerp(b,(float(i)+.5)/steps)
		var ground: float = game.county.ground_height(at.x,at.y)
		query.transform = Transform3D(basis,Vector3(at.x,ground+1.1,at.y))
		if not space.intersect_shape(query,1).is_empty(): return false
	return true
