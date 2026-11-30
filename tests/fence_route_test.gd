extends "res://tests/shift_test.gd"

const Routes := preload("res://scripts/guided_route.gd")
const Parking := preload("res://scripts/tow_parking.gd")

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game._action("play")
	rig = game.rig
	# The nearest point on County K or Kolpack is straight through the wire.
	# Check departures, a field destination, and a missed turn at Hoffmann's.
	check_route(Vector2(26,302),Vector2(0,375),"inside the south pasture")
	check_route(Vector2(426,533),Vector2(400,405),"inside the north pasture")
	check_route(Vector2(400,405),Vector2(426,533),"arriving in the north pasture")
	check_route(Vector2(426,350),Vector2(400,290),"missed Hoffmann gate")
	game.free()
	if not failures: print("CHECKS PASSED — field arrivals and missed turns clear real fences around the county")
	quit(int(failures>0))

func check_route(start: Vector2, goal: Vector2, label: String) -> void:
	rig.set_spawn(Vector3(start.x,0,start.y),0.)
	var route := Routes.path(game,Vector3(goal.x,0,goal.y))
	check(route.size()>1 and route[-1].is_equal_approx(goal), "complete route %s" % label)
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6,1.8,8.5)
	query.shape = box
	query.collision_mask = rig.bumper_query.collision_mask
	for i in range(1,route.size()):
		var a := route[i-1]
		var b := route[i]
		var direction := a.direction_to(b)
		var yaw := Basis(Vector3.UP,atan2(-direction.x,-direction.y))
		for step in ceili(a.distance_to(b))+1:
			var at := a.move_toward(b,step)
			if Parking._obstacle(rig,query,yaw,Vector3(at.x,0,at.y)):
				check(false,"%s hits scenery at %s on %s" % [label,at,route])
				return
