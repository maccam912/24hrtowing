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
	game.mode = "available"
	var office := Parking.destination(game)
	var road := Parking.pose(Vector3(0,0,-115),Vector3.FORWARD)
	var storage := Parking.pose(game.YardDrop.STORAGE.center,Vector3.LEFT)
	check_route("arriving from behind the closed yard",Vector2(-77,-77),office)
	check_route("leaving the evidence shed for County K",Vector2(-51,-45),road)
	check_route("filing from storage without striking the shed post",Vector2(-44,-77),office)
	game.county.fit_yard(true,true,true)
	await physics_frame
	await physics_frame
	check_route("arriving from behind the expanded yard",Vector2(-103.5,-74),storage,0.)
	var hold := Parking.pose(game.county.WestBay.CENTER+Vector3.RIGHT*7.3,Vector3.RIGHT,true)
	check_route("backing into the hold from a west stall",Vector2(-75,-78),hold)
	check_route("leaving the west stalls past the hold fences",Vector2(-91,-76),road)
	game.free()
	if failures == 0: print("CHECKS PASSED — truck clearance around the yard, through both gates and beside the office")
	quit(int(failures > 0))

func check_route(label: String, start: Vector2, goal: Dictionary, yaw := PI/2) -> void:
	rig.set_spawn(Vector3(start.x,0,start.y),yaw)
	var path := Routes.path(game,goal.point,goal.forward,goal.reverse_in)
	check(path.size()>1 and path[-1].distance_to(Vector2(goal.point.x,goal.point.z))<.1,label+" reaches the requested spot")
	if path.size()<2: return
	var box := BoxShape3D.new()
	box.size = Vector3(2.8,1.9,9.4)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = rig.bumper_query.collision_mask
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		var axis := a.direction_to(b)
		var rotation := Basis(Vector3.UP,atan2(-axis.x,-axis.y))
		for j in ceili(a.distance_to(b))+1:
			var at := a.move_toward(b,float(j))
			if Parking._obstacle(rig,query,rotation,Vector3(at.x,0,at.y)):
				check(false,"%s crosses a solid fixture at %s" % [label,at])
				return
