extends MeshInstance3D
## Snow-visible stencils in the world pass, clipped to the next stretch of road.
const Routes := preload("res://scripts/guided_route.gd")
const Parking := preload("res://scripts/tow_parking.gd")
const SPACING := 4.0
const LOOK_AHEAD := 68.0
const INK := Color("#674e39")
const CREAM := Color("#e8d9b8")

var path := PackedVector2Array()
var distances := PackedFloat32Array()
var progress := 0.0
var parking := {}
var _pickup_car_id := 0
var _pickup_pose := {}
var _reverse_start := INF
var _backing_leg := false
var _last_position := Vector2.INF
var _route_origin := Vector2.INF
var _route_heading := 0.
var _fittings_id := 0
var _station := -1
var _bay_visible := false
var _county: Node3D
var _surface := ImmediateMesh.new()
var _paint := StandardMaterial3D.new()

func _ready() -> void:
	mesh = _surface
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	hide()

func refresh(game, enabled: bool) -> void:
	if not enabled or not game.rig.in_cab:
		hide()
		parking = {}
		return
	var next := _destination(game)
	if next.is_empty():
		hide()
		parking = {}
		return
	var at: Vector3 = game.rig.get_truck_position()
	var here := Vector2(at.x,at.z)
	_county = game.county
	var fittings_id: int = _county.fittings_model.get_instance_id()
	if parking != next or _fittings_id != fittings_id:
		_fittings_id = fittings_id
		_rebuild(game,next)
	elif path.is_empty():
		# A truck stopped against a fence cannot follow a line until it has
		# room to turn. Retry when it moves, rather than at each HUD update.
		if here.distance_squared_to(_route_origin)>1. or absf(angle_difference(_route_heading,game.rig.heading))>.15:
			_rebuild(game,next)
	else:
		# Only compare the local stretch: the co-op turnaround runs close to
		# itself, and a truck still outbound must not jump to the return leg.
		var travel := here-_last_position if _last_position.is_finite() else Vector2.ZERO
		var nearest := _nearest(here,travel)
		if nearest.y > 7.0:
			_rebuild(game,next)
		else:
			progress = nearest.x
	_last_position = here
	if progress >= _reverse_start-2. and not _backing_leg:
		_backing_leg = true
		_station = -1
	visible = not path.is_empty()
	if not visible: return
	var station := floori(progress/SPACING)
	var bay_in_view := here.distance_squared_to(path[-1]) < LOOK_AHEAD*LOOK_AHEAD
	if station != _station or bay_in_view != _bay_visible:
		_station = station
		_bay_visible = bay_in_view
		_draw_marks()

func invalidate_pickup() -> void:
	_pickup_car_id = 0
	_pickup_pose = {}
	parking = {}

# Keep the chosen approach and bumper for the life of this casualty, including
# when the operator gets out, asks for directions or turns the guide off.
func _destination(game) -> Dictionary:
	if game.sightings.standstill.is_active():
		var standstill = game.sightings.standstill
		return Parking.pose(standstill.PARKING,Vector3.BACK)
	var case_stop: String = game.casework.guided_stop()
	if not case_stop.is_empty(): return game.casework.stop_parking(case_stop)
	if game.mode == "fieldwork" and game.job.get("case_id") == "ride":
		if game.job.has("tou_boarding"): return {}
		var tou: Vector3 = game.casework.tou_position()
		# Keep the passenger door facing the clearing and the ring in view.
		return Parking.pose(Vector3(game.County.CaseSites.ALDER_X,0,tou.z+8.),Vector3.FORWARD)
	if game.Route2Mail.active(game.job):
		var stage: String = game.Route2Mail.stage_of(game.job)
		if stage in ["detaching_roll", "lifting"]:
			return {}
		if stage == "waiting_approach":
			return Parking.route2_loose(game)
		if stage == "intake_waiting":
			return Parking.pose(game.YardDrop.STORAGE.center + Vector3.RIGHT * 9.5, Vector3.LEFT)
		if stage == "haul_attached" and bool(game.Route2Mail.state(game.job).get("missed_straight", false)):
			var check_pt: Vector2 = game.Route2Mail.KOLPACK_CHECK_POINT
			return Parking.pose(Vector3(check_pt.x, 0.0, check_pt.y), Vector3.FORWARD)
	if game.mode != "fieldwork" or game.job.get("kind") in Parking.VISIT_KINDS:
		return Parking.destination(game)
	if game.job.get("kind") == "passenger":
		if game.rig.phase == "boarding": return {} # The passenger is still walking to the stopped truck.
		if game.rig.phase == "passenger":
			var curb: Vector3 = game.Rides.target(game.job)
			if game.Rides.rider(game.job).drop == "esker":
				curb.z -= 3. # Stop on the road side of the pumps with room for the passenger door.
			return Parking.pose(curb,Vector3.RIGHT)
	var car: Node3D = game.rig.car
	if not is_instance_valid(car): return {}
	if car.get_instance_id() != _pickup_car_id:
		_pickup_car_id = car.get_instance_id()
		_pickup_pose = Parking.pickup(game)
	return _pickup_pose

func _rebuild(game, next: Dictionary) -> void:
	parking = next
	var truck: Vector3 = game.rig.get_truck_position()
	_route_origin = Vector2(truck.x,truck.z)
	_route_heading = game.rig.heading
	path = Routes.path(game,parking.point,parking.forward,parking.reverse_in)
	distances.resize(path.size())
	progress = 0.0
	_reverse_start = INF
	_backing_leg = false
	_station = -1
	if path.is_empty(): return
	distances[0] = 0.
	for i in range(1,path.size()):
		distances[i] = distances[i-1]+path[i-1].distance_to(path[i])

	# A backing bay can first require pulling forward over its own approach.
	# Finish that leg before drawing the dashes leading back into the bay.
	if parking.reverse_in:
		for i in range(path.size()-2,0,-1):
			var incoming := path[i-1].direction_to(path[i])
			var outgoing := path[i].direction_to(path[i+1])
			if incoming.dot(outgoing) < -.72:
				_reverse_start = distances[i]
				break

func in_parking_spot(rig) -> bool:
	if not visible: return false
	var hood: Vector3 = -rig.truck.global_basis.z
	return rig.flat_distance(rig.get_truck_position(),parking.point) < 2.6 and hood.dot(parking.forward) > .87

func driving_instruction(rig) -> String:
	if not visible: return ""
	var remaining := distances[-1]-progress
	if parking.reverse_in:
		if not _backing_leg and _reverse_start-progress < 13.:
			return "Pull up to the double bar. Stop there, then back into the marked corners."
		if remaining < 24. or _backing_leg:
			return "Back into the marked corners. The point marks the hood."
	if remaining > 15.:
		var ahead := progress+10.
		var i := clampi(distances.bsearch(ahead),1,path.size()-1)
		var direction := path[i-1].direction_to(path[i])
		var mark := path[i-1]+direction*(ahead-distances[i-1])
		var heading := Vector2.UP.rotated(-rig.heading)
		if heading.dot(_last_position.direction_to(mark)) < -.65:
			return "Turn around when there’s room. Follow the cream dashes back."
	return ""

func _nearest(here: Vector2, travel: Vector2) -> Vector2:
	if path.size() == 1: return Vector2(0.,here.distance_to(path[0]))
	var result := Vector2(progress,INF)
	var best_score := INF
	var first := maxi(1,distances.bsearch(maxf(0.,progress-8.)))
	for i in range(first,path.size()):
		if distances[i-1] > progress+30.: break
		if not _backing_leg and distances[i-1] >= _reverse_start: break
		if _backing_leg and distances[i] < _reverse_start: continue
		var point := Geometry2D.get_closest_point_to_segment(here,path[i-1],path[i])
		var along := distances[i-1]+point.distance_to(path[i-1])
		if along < progress-8. or along > progress+30.: continue
		var lateral := point.distance_to(here)
		var score := lateral
		if travel.length_squared() > .01:
			score += .45*(1.-travel.normalized().dot(path[i-1].direction_to(path[i])))
		if score < best_score:
			best_score = score
			result = Vector2(along,lateral)
	return result

func _draw_marks() -> void:
	_surface.clear_surfaces()
	var length := distances[-1]
	var end := minf(length-5.,progress+LOOK_AHEAD)
	if not _backing_leg: end = minf(end,_reverse_start-1.5)
	var station := maxi(1,_station)*SPACING
	if station > end and not _bay_visible: return
	_surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,_paint)
	while station <= end:
		var i := clampi(distances.bsearch(station),1,path.size()-1)
		var forward := path[i-1].direction_to(path[i])
		var at := path[i-1]+forward*(station-distances[i-1])
		_dash(at,forward)
		station += SPACING
	if not _backing_leg and _reverse_start <= progress+LOOK_AHEAD:
		var i := distances.bsearch(_reverse_start)
		var dir := path[i-1].direction_to(path[i])
		var across := Vector2(-dir.y,dir.x)*1.22
		_stroke(path[i]-across,path[i]+across)
		_stroke(path[i]-dir*.72-across,path[i]-dir*.72+across)
	if _bay_visible: _parking_marks()
	_surface.surface_end()

func _dash(at: Vector2, forward: Vector2) -> void:
	# A clipped front end gives each dash a direction even when the truck
	# is facing across the route. The underprint stays legible in headlight glare.
	var side := Vector2(-forward.y,forward.x)
	for inner in [false,true]:
		var width := .30 if inner else .44
		var tail := at-forward*(.65 if inner else .82)
		var tip := at+forward*(.62 if inner else .84)
		var front := at+forward*.24
		var color := CREAM if inner else INK
		var height := .110 if inner else .095
		_quad(tail-side*width,tail+side*width,front+side*width,front-side*width,color,height)
		_triangle(front-side*width,front+side*width,tip,color,height)

func _parking_marks() -> void:
	var center := Vector2(parking.point.x,parking.point.z)
	var hood := Vector2(parking.forward.x,parking.forward.z)
	var right := Vector2(-hood.y,hood.x)
	# Four open corners leave the wheels and painted bay visible. The pointed
	# stop bar marks the hood, independent of whether the approach is in reverse.
	for side: float in [-1.,1.]:
		for end: float in [-1.,1.]:
			var corner := center+right*side*1.96+hood*end*5.18
			_stroke(corner,corner-right*side*1.02)
			_stroke(corner,corner-hood*end*2.10)
		_stroke(center+hood*5.18+right*side*1.05,center+hood*5.85)

func _stroke(a: Vector2, b: Vector2) -> void:
	var along := a.direction_to(b)
	var side := Vector2(-along.y,along.x)
	_quad(a-side*.22-along*.07,b-side*.22+along*.07,b+side*.22+along*.07,a+side*.22-along*.07,INK,.113)
	_quad(a-side*.12,b-side*.12,b+side*.12,a+side*.12,CREAM,.128)

func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color, height: float) -> void:
	_triangle(a,b,c,color,height)
	_triangle(a,c,d,color,height)

func _triangle(a: Vector2, b: Vector2, c: Vector2, color: Color, height: float) -> void:
	_surface.surface_set_color(color)
	for point: Vector2 in [a,b,c]:
		var ground: Vector3 = _county.surface_point(Vector3(point.x,0,point.y))
		_surface.surface_add_vertex(ground+Vector3.UP*height)
