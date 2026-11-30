extends "res://tests/shift_test.gd"

const Parking := preload("res://scripts/tow_parking.gd")

func run() -> void:
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	game._action("play")
	rig = game.rig
	game.tow_guidance = true
	game.accept(game.campaign.ticket(1050,"mail"))
	await physics_frame
	await physics_frame
	for start: Vector3 in [game.SPAWN, Vector3(400,0,290), Vector3(400,0,390)]:
		rig.set_spawn(start, PI if start.z < 332 else 0.)
		game.drive_marks.parking = {}
		game._refresh()
		check_scene_route("initial wagon from %s" % start)
		if start != game.SPAWN:
			drive_guide(true)
			check(game.drive_marks.in_parking_spot(rig), "can drive to the stop bar and back into the lane from %s" % start)
	stop()
	check(rig._reaches() and not rig.needs_winch_position(), "marked parking reaches a clear wagon tow point")
	rig.in_cab = false
	stand(rig.car.position+Vector3.BACK*2.,rig.car.position)
	rig.interact() # flare
	var panel: Vector3 = rig.panel_point()
	stand(panel-rig.truck.global_basis.x,panel)
	rig.interact() # cable
	hook_wagon()
	stand(panel-rig.truck.global_basis.x,panel)
	for i in 900:
		rig._winch(true,DT)
		if game.Route2Mail.stage_of(game.job) == "broken_roll": break
	check(game.Route2Mail.stage_of(game.job) == "broken_roll", "pulling from the marked spot reaches the authored tow-eye break")
	for i in 240:
		game.route2.advance(DT,game,true)
	check(game.Route2Mail.stage_of(game.job) == "reconnect", "wagon settles for reconnection")
	rig.in_cab = true
	game._refresh()
	check_scene_route("reconnect after wagon rolls back")
	resume_shift()
	await physics_frame
	await physics_frame
	game.tow_guidance = true
	game._refresh()
	check_scene_route("continued reconnection")
	check(rig._reaches() and not rig.needs_winch_position(), "reconnection parking reaches the sound tow point")
	rig.in_cab = false
	hook_wagon()
	panel = rig.panel_point()
	stand(panel-rig.truck.global_basis.x,panel)
	for i in 2400:
		rig._winch(true,DT)
		if rig.phase == "at_lift": break
	check(rig.phase == "at_lift", "the actual winch draws the repaired wagon to the lift without catching the fence")
	rig.interact()
	check(rig.loaded and game.mode == "haul", "the repaired wagon straps onto the wheel-lift from the guided setup")
	rig.in_cab = true
	game._refresh()
	game.save()
	var loaded_checkpoint: Dictionary = game.saved_data.duplicate(true)
	drive_guide(false)
	check(game.Route2Mail.stage_of(game.job) == "detaching_roll", "the secured wagon clears the gate and reaches the Kolpack straight")
	# Also exercise a continued older hookup, facing away from the lane.
	game._restore(loaded_checkpoint)
	park_tow(Vector3(428.5,0,323),.38)
	game.drive_marks.parking = {}
	game._refresh()
	drive_guide(false)
	check(game.Route2Mail.stage_of(game.job) == "detaching_roll", "a wrecker hooked north of the boxes drives its load out around the house")
	game.free()
	if not failures: print("CHECKS PASSED — Route 2 guided driving from either approach, winch and reconnect, and loaded exits to the Kolpack straight")
	quit(int(failures>0))

func hook_wagon() -> void:
	var eye: Vector3 = rig.eyelet_point(rig.nearest_eyelet())
	stand(eye+Vector3.BACK*.7,eye)
	rig.interact()

# Operate the steering and pedals against the same dashes shown in the cab.
func drive_guide(pickup: bool) -> void:
	var guide = game.drive_marks
	var gear := 1.
	for tick in 6000:
		if tick % 4 == 0: game._refresh()
		if guide.path.size()<2: return
		if pickup and guide.in_parking_spot(rig): return
		if not pickup and game.Route2Mail.stage_of(game.job) != "haul_attached": return
		if guide._backing_leg and gear>0.:
			if rig.speed>.05:
				rig.set_controls(Vector2.ZERO,Vector2.ZERO,false,true,DT)
				continue
			gear = -1.
		var end := float(guide.distances[-1])
		if not guide._backing_leg: end = minf(end,guide._reverse_start)
		var look_ahead := (5.5 if gear<0. else 6.5) if pickup else 8.5
		var aim := minf(guide.progress+look_ahead,end)
		var index := clampi(guide.distances.bsearch(aim),1,guide.path.size()-1)
		var segment: Vector2 = guide.path[index-1].direction_to(guide.path[index])
		var target: Vector2 = guide.path[index-1]+segment*(aim-guide.distances[index-1])
		var offset := (target-Vector2(rig.truck.position.x,rig.truck.position.z))*gear
		var error := angle_difference(rig.heading,atan2(-offset.x,-offset.y))
		var limit := 4.2 if absf(error)>.15 else 7.0
		if pickup: limit = minf(3.,.7+maxf(0.,end-guide.progress)*.45)
		var steer := clampf(-error*2.4*gear,-1.,1.)
		rig.set_controls(Vector2(steer,-gear if absf(rig.speed)<limit else 0.),
			Vector2.ZERO,false,absf(rig.speed)>limit+.2,DT)
		if not pickup: game.route2.advance(DT,game,true)

func check_scene_route(label: String) -> void:
	var guide = game.drive_marks
	check(guide.visible and (guide.path.size()>1 or guide.in_parking_spot(rig)), "%s has a driving guide" % label)
	if not guide.visible or guide.path.size()<2: return
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.9,2.0,10.5)
	query.shape = box
	query.collision_mask = rig.bumper_query.collision_mask
	# Check the whole truck at metre intervals, including the turnaround and
	# backing leg. A clear final point alone misses a path through the fence.
	for i in range(1,guide.path.size()):
		var a: Vector2 = guide.path[i-1]
		var b: Vector2 = guide.path[i]
		var axis := a.direction_to(b)
		var basis := Basis(Vector3.UP,atan2(-axis.x,-axis.y))
		for j in ceili(a.distance_to(b))+1:
			var at := a.move_toward(b,float(j))
			if at.x < 380 or at.y < 280: continue
			if Parking._obstacle(rig,query,basis,Vector3(at.x,0,at.y)):
				check(false,"%s: full truck hits scenery at %s" % [label,at])
				return
	var pose: Dictionary = guide.parking
	var hood: Vector3 = pose.forward
	var parked := Basis(Vector3.UP,atan2(-hood.x,-hood.z))
	check(not Parking._obstacle(rig,query,parked,pose.point-hood*.85), "%s leaves both bumpers clear" % label)
